function [iWBM, iWBMcontrol, personalisationOverview] = persWBMmetabolomics(sex, metabolomicParams, varargin)
% Create a metabolomically personalised whole-body model (WBM) from metabolite data
%
% Takes the metabolomic parameters of one individual and adjusts the
% metabolite constraints of a provided WBM to create a personalised WBM.
% Call the function once per individual.
%
% USAGE:
%
%    [iWBM, iWBMcontrol, personalisationOverview] = persWBMmetabolomics(sex, metabolomicParams, varargin)
%
% INPUTS:
%    sex:                 string, sex of the subject ("male" or "female");
%                         not used, kept for compatibility
%    metabolomicParams:   table for one individual. Column 1 holds the ID and
%                         columns 2 to n are named by VMH metabolite ID.
%                         Row 1 holds the unit, row 2 the value and row 3 the
%                         compartment ('blood' or '[bc]', 'urine' or '[u]',
%                         'csf', '[csf]' or 'cerebrospinalfluid'). Units:
%                         umol/L (or µmol/L, uM), mmol/L, mg/dL, g/dL, pg/mL,
%                         ng/dL and, for urine only, umol/mmol creatinine (or
%                         µmol/mmol creatinine, mmol/mol creatinine).
%                         Metabolites with an empty or NaN value are skipped
%                         with a warning
%
% OPTIONAL INPUTS (name-value pairs in varargin):
%    iWBM:           an already physiologically personalised WBM to further
%                    personalise (default '')
%    iWBMcontrol:    a control WBM to carry through unchanged (default '')
%    resPath:        not used, kept for compatibility
%    Diet:           not used, kept for compatibility
%
% OUTPUTS:
%    iWBM:                       model with updated metabolite constraints
%                                (updated parameters described in
%                                `model.IndividualisedParameters`)
%    iWBMcontrol:                control WBM with no personalised adjustments
%    personalisationOverview:    table summarising, per individual and biofluid,
%                                the metabolite min/max concentrations applied
%                                and the reactions with a relaxed bound (see NOTE)
%
% NOTE: urine concentrations may be given per mmol creatinine (umol/mmol creatinine);
% concentrations per litre are divided by the urine creatinine of the model
% (MConUrCreatinineMin/Max), so the excretion limit is concentration x urine flow.
% Measured values take priority: where a bound set from a measured concentration
% crosses the existing other bound of the same reaction (lb > ub), that existing
% bound is moved to the new limit. These reactions are listed in a warning and in
% the column 'relaxed reactions' of personalisationOverview.
%
% .. Author: - Anna Sheehy, November 2024

parser = inputParser();

% Add required inputs (based on your description)
addRequired(parser, 'metabolomicParams', @istable);

% Add optional parameters
addParameter(parser, 'iWBM', '', @(x) isstruct(x));
addParameter(parser, 'iWBMcontrol', '', @(x) isstruct(x));
addParameter(parser, 'resPath', pwd, @ischar);
addParameter(parser, 'Diet', 'EUAverageDietNew', @(x) ischar(x) || isstring(x) || iscell(x));

% Parse required and optional inputs
parse(parser, metabolomicParams, varargin{:});

% Access the parsed inputs
metabolomicParams = parser.Results.metabolomicParams;
iWBM = parser.Results.iWBM;
iWBMcontrol = parser.Results.iWBMcontrol;
resPath = parser.Results.resPath;
Diet = parser.Results.Diet;

if ~isempty(parser.Results.iWBM)
    modelID = iWBM.ID;
elseif ~isempty(parser.Results.iWBMcontrol)
    modelID = iWBMcontrol.ID;
else 
    error('No model provided')
end

Type = 'direct';

% if control, skip to end
if isempty(parser.Results.iWBMcontrol)
    %% Collect MW for all metabolites
    DB = loadVMHDatabase();
    % Obtain molecular weights using computeMW and create table of metabolite name and moleceular weight
    formulae = DB.metabolites(~cellfun('isempty', DB.metabolites(:, 4)), 4); % Remove empty entries
    emptyIdx = find(cellfun('isempty', DB.metabolites(:, 4))); % Indices of original empty entries
    MW = getMolecularMass(formulae);
    metIDs = DB.metabolites(:, 1);
    metIDs(emptyIdx) = [];
    
    % Create the table
    AllMolecularWeights = table(metIDs, formulae, MW);
    %% Step Five: Update constraints based on new physiological parameters and biomass
    IndividualParameters = iWBM.SetupInfo.IndividualParameters;
    % Initialize tables for blood, urine, and CSF metabolites
    dataBC = {'met', 'minCon', 'maxCon'};
    dataU = {'met', 'minCon', 'maxCon'};
    dataCSF = {'met', 'minCon', 'maxCon'};
    overviewU = dataU;
    % physiologicalConstraintsHMDBbased reads urine concentrations per mmol
    % creatinine and multiplies them by the urine creatinine concentration
    % (mg/dL -> mmol/L, as there), so urine values per litre are divided by it
    MWCreat = 113.1179;
    urCreatMin = IndividualParameters.MConUrCreatinineMin*10/MWCreat;
    urCreatMax = IndividualParameters.MConUrCreatinineMax*10/MWCreat;

    for m=1:size(metabolomicParams, 2)-1
        met = metabolomicParams.Properties.VariableNames{m+1};
        Conc = cell2mat(metabolomicParams{2, m+1});
        if isempty(Conc) || any(isnan(Conc))
            warning('No value given for metabolite %s; it is skipped', met);
            continue
        end
        % use the VMH spelling of the metabolite ID, as in the model
        idx = find(strcmpi(AllMolecularWeights.metIDs, met), 1);
        if ~isempty(idx)
            met = AllMolecularWeights.metIDs{idx};
        end
        % convert units if needed
        % CONVERT TO MICROMOLE PER LITER
        % Determine the unit
        unit = string(metabolomicParams{1, m+1});
        if isempty(unit)
            error('Unit is missing for metabolite %s', met);
        end
        % the molecular weight is needed for mass units only
        if any(strcmp(unit, {'mg/dL', 'g/dL', 'pg/mL', 'ng/dL'}))
            MW = AllMolecularWeights.MW(idx);
            if isempty(MW)||MW == 0||isnan(MW)
                error('MW for %s unavailable in VMH database- please check metabolite name matched name on vmh.life', met);
            end
        end
        perCreatinine = false;
        switch unit
            case {'µmol/L', 'umol/L', 'uM'}
                Conc_umolL = Conc;
            case 'mg/dL'
                Conc_umolL = Conc*10^4/MW;
            case 'g/dL'
                Conc_umolL = Conc*10^7/MW;
            case 'pg/mL'
                % 1 pg/mL = 1 ng/L = 1e-3/MW umol/L
                Conc_umolL = Conc*10^-3/MW;
            case 'mmol/L'
                Conc_umolL = Conc*10^3;
            case 'ng/dL'
                % 1 ng/dL = 10 ng/L = 1e-2/MW umol/L
                Conc_umolL = Conc*10^-2/MW;
            case {'µmol/mmol creatinine', 'umol/mmol creatinine', 'mmol/mol creatinine'}
                % urine only: already in the unit used by physiologicalConstraintsHMDBbased
                perCreatinine = true;
            otherwise
                error('Unknown unit: %s', unit);
        end
        comp = string(metabolomicParams{3, m+1});
        isUrine = strcmp(comp, '[u]')||strcmp(comp, 'urine');
        if perCreatinine && ~isUrine
            error('Unit %s is only valid for urine (%s)', unit, met);
        end
        if strcmp(comp, '[bc]')||strcmp(comp, 'blood')
            % Append to blood table
            dataBC = [dataBC; {met, Conc_umolL * 0.8, Conc_umolL * 1.2}];
        elseif isUrine
            % Append to urine table, per mmol creatinine; the overview keeps umol/L
            if perCreatinine
                dataU = [dataU; {met, Conc * 0.8, Conc * 1.2}];
                overviewU = [overviewU; {met, Conc * 0.8 * urCreatMin, Conc * 1.2 * urCreatMax}];
            else
                if urCreatMin <= 0 || urCreatMax <= 0
                    error('Urine creatinine must be positive to convert urine concentrations (%s)', met);
                end
                dataU = [dataU; {met, Conc_umolL * 0.8 / urCreatMin, Conc_umolL * 1.2 / urCreatMax}];
                overviewU = [overviewU; {met, Conc_umolL * 0.8, Conc_umolL * 1.2}];
            end
        elseif strcmp(comp, '[csf]')||strcmp(comp, 'csf')||strcmp(comp, 'cerebrospinalfluid')
            % Append to CSF table
            dataCSF = [dataCSF; {met, Conc_umolL * 0.8, Conc_umolL * 1.2}];
        else
            error('No valid compartment found in input data for personalising metabolites. Please indlude an extra column in your input with blood, urine or csf')
        end
        
    end
    
   lb0 = iWBM.lb;
   ub0 = iWBM.ub;
   personalisationOverview = cell(0, 5); 
   if size(dataBC, 1) > 1
        iWBM = physiologicalConstraintsHMDBbased(iWBM, IndividualParameters, '',Type , dataBC, 'bc');
        personalisationOverview = [personalisationOverview; [repmat({modelID}, size(dataBC, 1) - 1, 1), repmat({'bc'}, size(dataBC, 1) - 1, 1), dataBC(2:end, :), ]];
    end
    
    if size(dataU, 1) > 1
        iWBM = physiologicalConstraintsHMDBbased(iWBM, IndividualParameters, '',Type , dataU, 'u');
        personalisationOverview = [personalisationOverview; [repmat({modelID}, size(overviewU, 1) - 1, 1), repmat({'u'}, size(overviewU, 1) - 1, 1), overviewU(2:end, :)]];
    end
    
    if size(dataCSF, 1) > 1
        iWBM = physiologicalConstraintsHMDBbased(iWBM, IndividualParameters, '',Type , dataCSF, 'csf');
        personalisationOverview = [personalisationOverview; [repmat({modelID}, size(dataCSF, 1) - 1, 1), repmat({'csf'}, size(dataCSF, 1) - 1, 1), dataCSF(2:end, :)]];
    end
    
    % Measured values take priority: where only one bound of a reaction was
    % set from a measured concentration and it now crosses the other bound
    % (lb > ub), move the other bound to the new limit
    lbSet = iWBM.lb ~= lb0;
    ubSet = iWBM.ub ~= ub0;
    crossed = iWBM.lb > iWBM.ub + 1e-9;
    iWBM.ub(crossed & lbSet & ~ubSet) = iWBM.lb(crossed & lbSet & ~ubSet);
    iWBM.lb(crossed & ubSet & ~lbSet) = iWBM.ub(crossed & ubSet & ~lbSet);
    relaxedIdx = find(crossed & (lbSet ~= ubSet));
    % list the relaxed reactions of each measured metabolite
    relaxedRxns = repmat({''}, size(personalisationOverview, 1), 1);
    if ~isempty(relaxedIdx)
        warning('Measured concentrations crossed existing bounds; the existing bound was moved to the measured limit for: %s', ...
            strjoin(iWBM.rxns(relaxedIdx)', ', '));
        for k = 1:numel(relaxedRxns)
            metRow = strcmp(iWBM.mets, [personalisationOverview{k, 3}, '[', personalisationOverview{k, 2}, ']']);
            relaxedRxns{k} = strjoin(iWBM.rxns(relaxedIdx(full(any(iWBM.S(metRow, relaxedIdx), 1))))', ', ');
        end
    end
 
    % Convert to table if needed
    personalisationOverview = cell2table([personalisationOverview, relaxedRxns], 'VariableNames', {'ID', 'biofluid', 'met', 'min concentration', 'max concentration', 'relaxed reactions'});
else
    % Run the control through the same process
    dataE = {'ID', 'min concentration', 'max concentration'};
    IndividualParameters = iWBMcontrol.SetupInfo.IndividualParameters;
    iWBMcontrol = physiologicalConstraintsHMDBbased(iWBMcontrol, IndividualParameters, '',Type , dataE, 'bc');
    iWBMcontrol = physiologicalConstraintsHMDBbased(iWBMcontrol, IndividualParameters, '',Type , dataE, 'u');
    iWBMcontrol = physiologicalConstraintsHMDBbased(iWBMcontrol, IndividualParameters, '',Type , dataE, 'csf');
    
    %Save the description of parameter updates and parameter calculation
    personalisationOverview = dataE;
end