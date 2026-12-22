function [iWBM, iWBMcontrol_female, iWBMcontrol_male, persParams] = persWBM(metadata, varargin)
% Create physiologically personalised whole-body models (WBMs) from metadata
%
% Takes physiological parameters for one or several individuals and adjusts
% the parameters of a provided WBM (or of Harvey/Harvetta) to create a
% personalised WBM. Physiological parameters are computed from whatever data
% are available (e.g. cardiac output is used directly if given, otherwise
% derived from stroke volume). Details of every calculation are stored in the
% personalised model output and in the accompanying Excel file.
%
% USAGE:
%
%    [iWBM, iWBMcontrol_female, iWBMcontrol_male, persParams] = persWBM(metadata, varargin)
%
% INPUT:
%    metadata:    physiological parameters, either as a struct (to personalise
%                 one model) or a path to a .csv or .xlsx file (batch
%                 personalisation). When a struct, fields used:
%
%                   * .sex - "male" or "female" (required)
%                   * other fields as in `standardPhysiolDefaultParameters`
%                     (e.g. .bodyWeight in kg, .CardiacOutput and
%                     .GlomerularFiltrationRate in ml/min); missing fields keep
%                     the default. If .HeartRate or .StrokeVolume is given
%                     without .CardiacOutput, cardiac output = HeartRate x
%                     StrokeVolume. .UrineCreatinine sets urine creatinine (mg/dL)
%
%                 When a file: row 1 holds the parameter names, row 2 the units
%                 and each further row one subject. The 'ID' column (or column 1
%                 if there is none) names the output model; a 'sex' column is
%                 required. Names are matched ignoring case, spaces and
%                 underscores. Parameters (units): body weight or weight (kg,
%                 lb), height (cm, ft, in), age (years, months, days), heart rate
%                 (bpm), stroke volume (ml), cardiac output (l/min, ml/min),
%                 hematocrit (fraction or %), urine creatinine or urinary
%                 creatinine (mg/dL, mmol/L, umol/L), GFR or glomerular
%                 filtration rate (ml/min, ml/min/1.73 m2).
%                 Missing or non-numeric values keep the default. If GFR is not
%                 given, the default is kept. Height and age are stored but do
%                 not change the model, except that height and weight convert a
%                 GFR per 1.73 m2 to absolute GFR (Du Bois body surface area).
%
% OPTIONAL INPUTS (name-value pairs in varargin):
%    persPhysiology:    cell array of the non-metabolite parameters in the
%                       metadata to personalise the model with (default {})
%    femaleWBM:         a female WBM, or a path to it; if empty Harvetta is
%                       loaded (default '')
%    maleWBM:           a male WBM, or a path to it; if empty Harvey is loaded
%                       (default '')
%    resPath:           path in which to store the personalised model and
%                       outputs (default the current directory)
%    persMetabolites:   cell array of metabolites to also personalise from
%                       metabolomic data; if empty this step is skipped
%                       (default {})
%    Diet:              diet option (default 'EUAverageDiet')
%    solver:            LP solver to use (default '')
%
% OUTPUTS:
%    iWBM:                  personalised model with updated physiological
%                           parameters (described in
%                           `model.IndividualisedParameters`)
%    iWBMcontrol_female:    unpersonalised control WBM for female subjects
%                           (a copy of the supplied model or of Harvetta)
%    iWBMcontrol_male:      unpersonalised control WBM for male subjects
%                           (a copy of the supplied model or of Harvey)
%    persParams:            details of the updated parameters and how they were
%                           calculated (also written to an Excel file)
%
% .. Author: - Anna Sheehy, November 2024

parser = inputParser();

% Add required inputs
addRequired(parser, 'metadata', @(x) ischar(x) || isstring(x) || isstruct(x));

% Add optional parameters
addParameter(parser, 'persPhysiology',{}, @iscell);
addParameter(parser, 'femaleWBM', '', @(x) isstruct(x) || ischar(x) || isstring(x));
addParameter(parser, 'maleWBM',   '', @(x) isstruct(x) || ischar(x) || isstring(x));
addParameter(parser, 'resPath', pwd, @ischar);
addParameter(parser, 'persMetabolites',{}, @iscell);
addParameter(parser, 'Diet', '', @ischar);

addParameter(parser, 'solver', '', @ischar);

% Parse required and optional inputs
parse(parser, metadata, varargin{:});

% Access the parsed inputs
metadata = parser.Results.metadata;
if isstring(metadata)
    metadata = char(metadata);
end
persPhysiology = parser.Results.persPhysiology;
femaleWBM = parser.Results.femaleWBM;
maleWBM = parser.Results.maleWBM;
resPath = parser.Results.resPath;
persMetabolites = parser.Results.persMetabolites;
Diet = parser.Results.Diet;
solver = parser.Results.solver;

metadataStruct = 0;

% Decide what metadata is
if isstruct(metadata)
    disp(' > Detected metadata structure, ensuring all required paramteres are present');
    % Rename user defined Individual parameters
    IndividualParametersP = metadata;
    IndividualParametersP.sex = lower(strtrim(char(IndividualParametersP.sex)));
    sex = IndividualParametersP.sex;
    standardPhysiolDefaultParameters;
    % Ensure all fields from IndividualParameters are in metadata
    fields = fieldnames(IndividualParameters);
    for i = 1:numel(fields)
        if ~isfield(IndividualParametersP, fields{i})
            IndividualParametersP.(fields{i}) = IndividualParameters.(fields{i});
        end
    end
    % Cardiac output from heart rate and stroke volume if it is not given
    if ~isfield(metadata, 'CardiacOutput') && (isfield(metadata, 'HeartRate') || isfield(metadata, 'StrokeVolume'))
        IndividualParametersP.CardiacOutput = IndividualParametersP.HeartRate * IndividualParametersP.StrokeVolume; % ml/min
    end
    % If urine creatinine (mg/dL) is provided, calculate min and max (+/- 10%)
    % to use for constraining metabolite exchange in urine
    fn = fieldnames(IndividualParametersP);
    idx = find(ismember(normName(fn), ["urinecreatinine", "urinarycreatinine"]), 1);
    if isempty(idx)
        idx = find(normName(fn) == "creatinine", 1);
        if ~isempty(idx)
            warning('Field ''creatinine'' is used as urine creatinine; it must be measured in urine, not serum.')
        end
    end
    if ~isempty(idx)
        Cn = IndividualParametersP.(fn{idx});
        IndividualParametersP.MConUrCreatinineMin = Cn * 0.9;
        IndividualParametersP.MConUrCreatinineMax = Cn * 1.1;
    end
    metadataStruct = 1;
else
    
    if ~ischar(metadata)
        error('metadata data does not satisfy the input requirments (iscell, ischar, isstruct)')
    else
        disp('Detected metadata is file path, reading and checking table');
        % Locate metadata file allowing for .csv or .xlsx ('_processed'
        % removal relevant only if running this function as part of the
        % Persephone pipeline)
        unprocessedMetadata = strrep(metadata, '_processed.xlsx', '');
        d = dir([unprocessedMetadata, '*']);
        match = d(endsWith({d.name}, {'.csv', '.xlsx'}, 'IgnoreCase', true));

        if isempty(match)
            error('No matching metadata file (.csv or .xlsx) found.')
        end
        % Set unprocessedMetadata to full path of matched file
        unprocessedMetadata = fullfile(match(1).folder, match(1).name);
        
        % Read the metadata table. If the variable names have more than 64
        % characters, the variable names in the table will be truncated. We account
        % for this later, so this warning is ignored here.
        warning('off')
        opts = detectImportOptions(metadata, 'VariableNamingRule', 'preserve');
        opts = setvartype(opts, opts.VariableNames(1), 'string');
        Data = readtable(metadata, opts);
        warning('on')
        
        % Check if metadata table is not empty
        validateattributes(Data, {'table'}, {'nonempty'}, mfilename, 'metadataTable')
        % Remove the units row if it was read as data
        if any(strcmpi(strtrim(string(Data{1, 1})), ["unit", "units"]))
            Data(1, :) = [];
        end

        % The variable names in the metadata table will be truncated if the names
        % are longer than 64 characters. Read the true variable names and store
        % them in the VariableDescriptions property.
        % Next, the first 2 lines of the metadata are loaded
        metadataCell = readcell(unprocessedMetadata,"TextType","string",'Range', '1:2');
        unitRow = string(metadataCell(2,:));
        unitRow(ismissing(unitRow)) = ""; % blank unit cells
        Data.Properties.VariableUnits = unitRow;
        
    end
end




disp(' > Personalisation of WBMs will now be performed')
% check if the solver is defined by the user
if ~isempty(solver)
    evalc('changeCobraSolver(solver, ''LP'');');
else
    % otherwise use the default solver (*note: glpk takes excessive time
    % running microbiotaModelSimulator: it is recommeneded to skip this
    % step if you don't have a different solver and manually apply the diet
    % instead using setDietConstraints -Anna Sheehy Jan 2025
    global CBT_LP_SOLVER
    if isempty(CBT_LP_SOLVER)
        initCobraToolbox;
    end
end


if isempty(Diet)
    Diet = 'EUAverageDiet';
    disp(' > No valid diet provided, average European diet will be used')
end


% Use column 1 as the ID if there is no ID column
if ~metadataStruct && ~any(strcmpi(Data.Properties.VariableNames, 'ID'))
    warning('No ID column found; column 1 (%s) is used as the ID.', Data.Properties.VariableNames{1})
    Data.Properties.VariableNames{1} = 'ID';
end
% Check Data has units stored in table properties
if ~metadataStruct && ~strcmpi('ID', Data.Properties.VariableNames{1})
    error('Please ensure column 1 of your metadata is ID and is labelled accordingly')
elseif ~metadataStruct && isempty(Data.Properties.VariableUnits)
    error('Please ensure row 2 of your metadata contains units and is labelled accordingly')
end

% Parameters that can be personalised (names are matched ignoring case,
% spaces and underscores)
AllParams = {
    'age'; ...
    'modelID'; ...
    'body weight';...
    'weight'; ...
    'height';...
    'sex'; ...
    'heart rate'; ...
    'bpm'; ...
    'stroke volume'; ...
    'cardiac output';...
    'hematocrit'; ...
    'urine creatinine'; ...
    'urinary creatinine'; ...
    'creatinine'; ....
    'glomerular filtration rate'; ...
    'GFR'};
% Parameters that are recognised but not used
UnusedParams = {'body fat'; 'lean body mass'; 'blood flow rate'};

% Check that the data given matches the parameters that can be personalised
% Ensure male and female are not m and f, ensure column 1 is paramters and
% column 2 is units
% Data = processMetadata(Data);
% Check sex is in metadata
if metadataStruct
    sex = IndividualParametersP.sex;
    sexType = sex;
else
    sexCol = find(strcmpi(Data.Properties.VariableNames, 'sex'));
end
%
if ~metadataStruct && numel(sexCol) ~= 1
    error("Sex info not found in metadata (one column named 'sex' is required)")
elseif ~metadataStruct
    sexType = unique(lower(strtrim(string(Data{:, sexCol}))));
    if ~all(ismember(sexType, ["male", "female"]))
        error("Sex must be 'male' or 'female' for every subject, please check your metadata")
    elseif numel(sexType) == 2
        % check if subjects are mixed
        disp(" > Cohort includes both male and female subjects")
        sexType = 'mixed';
    elseif sexType == "male"
        % check if all sunjects are male
        disp("All subjects are male")
        sexType = 'male';
        clear femaleWBM
    elseif sexType == "female"
        % check if all subjects are female
        disp("All subjects are female")
        sexType = 'female';
        clear maleWBM
    end
end


% Check that each parameter specified to be used in personalisation is usable, display warning for those that
% will be excluded
if ~isempty(persPhysiology)
    personalisingPhys = true;
    known = ismember(normName(persPhysiology), normName([AllParams; UnusedParams]));
    if ~all(known)
        warning('Parameter(s) %s do not match any parameter that can be personalised and are ignored. Please check spelling and check function annotation for parameters that can be personalised', join(string(persPhysiology(~known)), ', '));
    end
else
    personalisingPhys = false;
    disp(' > persPhysiology not provided as input')
end

if ~isempty(parser.Results.persMetabolites)
    personalisingMets = true;
else
    personalisingMets = false;
    disp(' > persMetabolites not provided as input')
end

% If neither physiological or metabolomic paramters were speficief to
% personalise with, compare the parameters in the metadata to those we can
% personalise and extract the relevant parameters
if ~metadataStruct && ~personalisingPhys && ~personalisingMets
    fprintf(' > No parameters from metadata were specified to be used in personalisation\n');
    
    % Match variable names (ignoring case, spaces and underscores)
    vars = Data.Properties.VariableNames;
    matches = ismember(normName(vars), normName([AllParams; UnusedParams]));
    persPhysiology = vars(matches);
    
    if isempty(persPhysiology)
        error(['No valid parameters found in metadata for personalising WBMs.\n' ...
            'Check names against valid list: %s'], strjoin(AllParams, ', '));
    end
    
    fprintf('> Using matched parameters from metadata to personalise:\n');
    disp(persPhysiology);
    personalisingPhys = true;
elseif  metadataStruct && ~personalisingPhys && ~personalisingMets
    personalisingPhys = true;
end

% Warn about recognised parameters that are not used, and about a column
% named only 'creatinine'
if ~metadataStruct && personalisingPhys
    names = normName(persPhysiology);
    unused = persPhysiology(ismember(names, normName(UnusedParams)));
    if ~isempty(unused)
        warning('These parameters are recognised but not used, and are ignored: %s', join(string(unused), ', '));
    end
    if any(names == "creatinine") && ~any(ismember(names, ["urinecreatinine", "urinarycreatinine"]))
        warning('Column ''creatinine'' is used as urine creatinine; it must be measured in urine, not serum.')
    end
end

disp(" > All parameters are valid");
%% Step 2: Take each model iteratively, collect the available data and convert any units where necessary
% check if female control already exists on resPath
maleControlCreated = isfile(fullfile(resPath, 'iWBMcontrol_male.mat'));

% Create male control if not already completed and metadata contains
% male models
if sexType == "male" || sexType == "mixed"
    if isempty(maleWBM)
        maleWBM = loadPSCMfile('Harvey');
        iWBMcontrol_male = maleWBM;
    elseif isstruct(maleWBM)
        iWBMcontrol_male = maleWBM;
    elseif ischar(maleWBM) || isstring(maleWBM)
        maleWBM = load(maleWBM);
        % Unwrap a model saved as a variable (not with -struct)
        if ~isfield(maleWBM, 'rxns')
            f = fieldnames(maleWBM);
            maleWBM = maleWBM.(f{1});
        end
        iWBMcontrol_male = maleWBM;
    else
        error("Cannot read input maleWBM")
    end
    if maleControlCreated == 0
        % run control through with no adjustments
        sex = "male";
        standardPhysiolDefaultParameters;
        iWBMcontrol_male = physiologicalConstraintsHMDBbased(iWBMcontrol_male,IndividualParameters);
        iWBMcontrol_male.SetupInfo.IndividualParameters = IndividualParameters;
        iWBMcontrol_male.ID = "male control";
        % if using metabolomic parameters also carry out step as control
        if ~isempty(parser.Results.persMetabolites)
            cParam = table();
            [~, iWBMcontrol_male] = persWBMmetabolomics(sex, cParam, 'iWBMcontrol', iWBMcontrol_male);
        end
        % Open brain CO2 export (BBB_CO2[CSF]exp is capped at 0.015 mmol/day in the model files; see setBrainCO2Export)
        iWBMcontrol_male = tempRQFixes(setBrainCO2Export(iWBMcontrol_male));   % TEMPORARY: see tempRQFixes
        save(fullfile(resPath, 'iWBMcontrol_male.mat'),'-struct', 'iWBMcontrol_male');
    else
        disp(' > Male WBM control creation skipped')
        iWBMcontrol_male = 'Male WBM control creation skipped';
    end
else
    iWBMcontrol_male = "No male sample found in the metadata";
end

%check if female control already exists on resPath
femaleControlCreated = isfile(fullfile(resPath, 'iWBMcontrol_female.mat'));

% Create female control if not already completed and metadata contains
% female models
if sexType == "female" || sexType == "mixed"
    if isempty(femaleWBM)
        femaleWBM = loadPSCMfile('Harvetta');
        iWBMcontrol_female = femaleWBM;
    elseif isstruct(femaleWBM)
        iWBMcontrol_female = femaleWBM;
    elseif ischar(femaleWBM) || isstring(femaleWBM)
        femaleWBM = load(femaleWBM);
        % Unwrap a model saved as a variable (not with -struct)
        if ~isfield(femaleWBM, 'rxns')
            f = fieldnames(femaleWBM);
            femaleWBM = femaleWBM.(f{1});
        end
        iWBMcontrol_female = femaleWBM;
    else
        error("Cannot read input femaleWBM")
    end
    if femaleControlCreated == 0
        % run control through with no adjustments
        sex = "female";
        standardPhysiolDefaultParameters
        iWBMcontrol_female = physiologicalConstraintsHMDBbased(iWBMcontrol_female,IndividualParameters);
        iWBMcontrol_female.SetupInfo.IndividualParameters = IndividualParameters;
        iWBMcontrol_female.ID = "female control";
        % if using metabolomic parameters also carry out step as control
        
        if ~isempty(parser.Results.persMetabolites)
            cParam = table();
            [~, iWBMcontrol_female] = persWBMmetabolomics(sex, cParam, 'iWBMcontrol', iWBMcontrol_female);
        end
        % Open brain CO2 export (BBB_CO2[CSF]exp is capped at 0.015 mmol/day in the model files; see setBrainCO2Export)
        iWBMcontrol_female = tempRQFixes(setBrainCO2Export(iWBMcontrol_female));   % TEMPORARY: see tempRQFixes
        save(fullfile(resPath, 'iWBMcontrol_female.mat'),'-struct', 'iWBMcontrol_female');
    else
        disp(' > Female WBM control creation skipped')
        iWBMcontrol_female = 'Female WBM control creation skipped';
    end
else
    iWBMcontrol_female = 'No females samples found in the metadata';
end

%% Step 3: Process the data for each  model and update Individualized paramteres based on the metadata
% Check if some models are already created and remove them from data if so
if ~metadataStruct
    origSizeData = size(Data, 1);
    fprintf(' > There are %d models found in the metadata.\n', origSizeData);
    fileList = dir(fullfile(resPath, 'iWBM_*.mat'));
    existingIDs = extractBetween({fileList.name}, 'iWBM_', '.mat');
    existingIDs = string(existingIDs);
    
    % Filter Data table to remove already created models
    mask = ~ismember(string(Data{:,1}), existingIDs);
    Data = Data(mask, :);
    numModels = size(Data, 1);
    if numModels == 0
        fprintf(' > All models found to be created, skipping personalisation')
        iWBM = 'complete';
    else
        fprintf(' > %d of %d models in the metadata have already been personalised, %d models will now be personalised.\n', (origSizeData-numModels), origSizeData, numModels)
    end
    % extract units
    units = cell2table(Data.Properties.VariableUnits);
    units.Properties.VariableNames = Data.Properties.VariableNames;
else 
    numModels = 1;
end

% Define file path and check existence
persParamsFile = fullfile(resPath, 'persParameters.xlsx');

if isfile(persParamsFile)
    [~, sheets] = xlsfinfo(persParamsFile); % Get sheet names
    % Load sheets if they exist
    if ismember('PhysiologicalParameters', sheets)
        persParamsCheck = true;
        persParams = readtable(persParamsFile, 'Sheet', 'PhysiologicalParameters');
        fprintf(' > Loaded %d PhysiologicalParameters entries.\n', height(persParams));
        newNames = { ...
            'MConUrCreatinineMax', 'MConUrCreatinineMin', 'MConDefaultBc', ...
            'MConDefaultCSF', 'MConDefaultUrMax', 'MConDefaultUrMin'};
        oldNames = { ...
            'Max conc of creatinine in the urine', ...
            'Min conc of creatinine in the urine', ...
            'Max conc of a metabolite in the blood plasma', ...
            'Max conc of a metabolite in the CSF', ...
            'Max conc of a metabolite in the urine', ...
            'Min conc of a metabolite in the urine'};
        
        for k = 1:numel(oldNames)
            j = strcmp(persParams.Properties.VariableNames, oldNames{k});
            if any(j), persParams.Properties.VariableNames{j} = newNames{k}; end
        end
    else
        persParamsCheck = false;
        warning('Missing sheet: PhysiologicalParameters');
    end
    
    if ismember('MetabolomicParameters', sheets)
        persParamsMCheck = true;
        persParamsM = readtable(persParamsFile, 'Sheet', 'MetabolomicParameters');
        fprintf(' > Loaded %d MetabolomicParameters entries.\n', height(persParamsM));
    else
        persParamsMCheck = false;
        warning('Missing sheet: MetabolomicParameters');
    end
else
    persParamsCheck = false;
    persParamsMCheck = false;
end


conflictingBoundsAll = table();
for s = 1:numModels
    clear conflictingBounds
    if personalisingPhys == 1
        if ~metadataStruct
            % extract relevant data
            dataCurrent = Data(s, :);
            warning('off', 'all')
            % delete empty rows need to get working or just use paramsPhysiology
            dataCurrent = [units; dataCurrent];
            keepIndices = find(ismember(normName(dataCurrent.Properties.VariableNames), normName(persPhysiology)));
            dataCurrent = dataCurrent(:, unique([1, keepIndices, sexCol], 'stable'));
            warning('on', 'all')

            % Update based on the subject
            % SEX
            sexID = find(strcmp(lower(dataCurrent.Properties.VariableNames),'sex'));
            sex = lower(strtrim(string(dataCurrent{2, sexID})));
            
            % Load the default parameters
            standardPhysiolDefaultParameters;
            IndividualParameters.sex = sex;
            if sex  == "male"
                WBMcurrent = maleWBM;
            else
                WBMcurrent = femaleWBM;
            end
            
            % Create table to save detail on source of parameter (user define,
            % default, calculated using x)
            % Create a 1-row table from the structure
            fieldsToDelete = {'bloodFlowData', 'OrgansWeights', 'bloodFlowPercCol', 'bloodFlowOrganCol'};
            paramSource = rmfield(IndividualParameters, fieldsToDelete);
            paramSource = struct2table(paramSource);
            % Add some constant descriptions
            paramSource.sex = 'User defined';
            paramSource.BloodVolume = 'Estimated based on sex, height & weight';
            
            % ID
            if any(strcmp(lower(dataCurrent.Properties.VariableNames), 'id'))
                idxID = find(strcmp(lower(dataCurrent.Properties.VariableNames),'id'));
                ID = dataCurrent{2, idxID};
                IndividualParameters.ID = ID;
                paramSource.ID = 'User defined';
                WBMcurrent.ID = ID;
            end
            
            % Each parameter keeps its default when its column is absent or its
            % value is missing or not numeric (source 'Default (missing)')
            % BODY WEIGHT
            [Wt, currentUnit, src] = readParam(dataCurrent, {'body weight', 'weight'});
            if ~isnan(Wt) && any(currentUnit == ["kg", "kgs", "lb", "lbs"])
                if any(currentUnit == ["lb", "lbs"])
                    Wt = Wt * 0.453592; % lb to kg
                end
                IndividualParameters.bodyWeight = Wt;
                src = 'User defined';
            elseif ~isnan(Wt)
                warning("Unable to read weight for patient %s, default weight will be applied", ID)
                src = 'Default';
            end
            paramSource.bodyWeight = src;

            % AGE
            [Age, currentUnit, src] = readParam(dataCurrent, {'age'});
            if ~isnan(Age)
                if currentUnit == "days"
                    Age = Age / 365;
                elseif currentUnit == "months"
                    Age = Age / 12;
                elseif ~any(currentUnit == ["years", "yrs"])
                    error('Age not provided in a valid unit');
                end
                IndividualParameters.Age = Age;
                src = 'User defined (stored, not used)';
            end
            paramSource.Age = src;

            % HEIGHT
            [Ht, currentUnit, src] = readParam(dataCurrent, {'height'});
            if ~isnan(Ht) && any(currentUnit == ["cm", "ft", "in"])
                if currentUnit == "ft"
                    Ht = Ht * 30.48;
                elseif currentUnit == "in"
                    Ht = Ht * 2.54;
                end
                IndividualParameters.Height = Ht;
                src = 'User defined (used only to convert GFR per 1.73 m2)';
            elseif ~isnan(Ht)
                warning("Unable to read height for patient %s, default height will be applied", ID)
                src = 'Default';
            end
            paramSource.Height = src;

            % HEART RATE
            [HR, currentUnit, src] = readParam(dataCurrent, {'heart rate', 'bpm'});
            if ~isnan(HR)
                if currentUnit ~= "bpm"
                    error('Heart rate must be provided in bpm');
                end
                IndividualParameters.HeartRate = HR;
                src = 'User defined';
            end
            paramSource.HeartRate = src;

            % STROKE VOLUME
            [SV, currentUnit, src] = readParam(dataCurrent, {'stroke volume'});
            if ~isnan(SV)
                if currentUnit ~= "ml"
                    error('Stroke volume must be provided in ml');
                end
                IndividualParameters.StrokeVolume = SV;
                src = 'User defined';
            end
            paramSource.StrokeVolume = src;

            % HEMATOCRIT
            [Hmt, ~, src] = readParam(dataCurrent, {'hematocrit'});
            if ~isnan(Hmt)
                % convert % to decimal
                if Hmt > 1
                    Hmt = Hmt / 100;
                end
                IndividualParameters.Hematocrit = Hmt;
                src = 'User defined';
            end
            paramSource.Hematocrit = src;

            % URINE CREATININE (a column named only 'creatinine' is used if
            % there is no urine creatinine column)
            [Cn, currentUnit, src] = readParam(dataCurrent, {'urine creatinine', 'urinary creatinine'});
            if strcmp(src, 'Default')
                [Cn, currentUnit, src] = readParam(dataCurrent, {'creatinine'});
            end
            if ~isnan(Cn)
                if currentUnit == "mmol/l"
                    Cn = Cn * 11.312; % to mg/dL
                elseif currentUnit == "umol/l"
                    Cn = Cn / 88.42; % to mg/dL
                elseif currentUnit ~= "mg/dl"
                    error('Urine creatinine must be provided in mg/dL, mmol/L or umol/L');
                end
                IndividualParameters.MConUrCreatinineMin = Cn*0.9;
                IndividualParameters.MConUrCreatinineMax = Cn*1.1;
                src = 'User defined';
            end
            paramSource.MConUrCreatinineMin = src;
            paramSource.MConUrCreatinineMax = src;

            
            
%             % LEAN BODY MASS
%             if any(strcmp(lower(dataCurrent.Properties.VariableNames),'lean body mass'))
%                 idxLBM = find(strcmp(lower(dataCurrent.Properties.VariableNames),'lean body mass'));
%                 if size(idxLBM, 2)>1
%                     error('More than one column header in the metadata contains the paramter lean body mass!')
%                 end
%                 LBM = cell2mat(dataCurrent{2, idxLBM});
%                 currentUnit = dataCurrent{1, idxLBM};
%                 if strcmp(currentUnit, "g")
%                     LBM = LBM / 1000; % Convert grams to kilograms
%                 elseif strcmp(currentUnit, "kg")
%                     % No conversion needed
%                 else
%                     error('Lean body mass must be provided in g or kg');
%                 end
%                 IndividualParameters.LeanBodyMass = LBM;
%                 paramSource.LeanBodyMass = 'User defined';
%             else
%                 %paramSource.LeanBodyMass = 'Default';
%             end
            
%             % BODY FAT PERCENTAGE
%             if any(strcmp(lower(dataCurrent.Properties.VariableNames),'body fat'))
%                 idxBF = find(strcmp(lower(dataCurrent.Properties.VariableNames),'body fat'));
%                 if size(idxBF, 2)>1
%                     error('More than one column header in the metadata contains the paramter body fat!')
%                 end
%                 BF = cell2mat(dataCurrent{2, idxBF});
%                 currentUnit = dataCurrent{1, idxBF};
%                 if ~strcmp(currentUnit, '%') && strcmp(currentUnit, 'kg')
%                     BF = (BF /Wt)*100;
%                 elseif strcmp(currentUnit, 'g')
%                     BF = (BF/(Wt*1000))*100;
%                 elseif isempty(currentUnit)
%                     warning('Body weight (Wt) is in the wrong unit or conversion is not possible.');
%                 end
%                 IndividualParameters.BodyFat = BF;
%                 paramSource.BodyFat = 'User defined';
%             else
%                 %paramSource.BodyFat = 'Default';
%             end
            
            clear idxAge idxBF idxBFR idxCn idxCO idxGFR idxHmt idxHR idxHt idxID idxLBM idxSex idxSV idxWt Age Col Cols cParam currentUnit Hmt Ht Numbers Wt
           
            % CARDIAC OUTPUT
            [CO, currentUnit] = readParam(dataCurrent, {'cardiac output'});
            if ~isnan(CO)
                if currentUnit == "l/min"
                    CO = CO*1000;
                elseif currentUnit ~= "ml/min"
                    error("Cardiac Output Unit not valid")
                end
                IndividualParameters.CardiacOutput = CO;
                paramSource.CardiacOutput = 'User defined';
            else
                % Calculate from heart rate and stroke volume (given or default)
                IndividualParameters.CardiacOutput = IndividualParameters.HeartRate * IndividualParameters.StrokeVolume; % in ml/min = beats/min * ml/beat
                paramSource.CardiacOutput = 'Calculated from heart rate and stroke volume';
            end

            % GLOMERULAR FILTRATION RATE (the default is kept if not given)
            [GFR, currentUnit, src] = readParam(dataCurrent, {'glomerular filtration rate', 'GFR'});
            if ~isnan(GFR)
                if any(currentUnit == ["ml/min/1.73m^2", "ml/min/1.73m2"])
                    if strcmp(paramSource.bodyWeight, 'User defined') && startsWith(paramSource.Height, 'User defined')
                        % Absolute GFR = GFR x BSA/1.73, with the Du Bois body
                        % surface area (m2; weight in kg, height in cm)
                        % (Du Bois and Du Bois, 1916, https://doi.org/10.1001/archinte.1916.00080130010002)
                        BSA = 0.007184 * IndividualParameters.bodyWeight^0.425 * IndividualParameters.Height^0.725;
                        GFR = GFR * BSA / 1.73;
                        src = 'User defined, x BSA/1.73 (Du Bois)';
                    else
                        warning('GFR for patient %s is per 1.73 m2 but weight or height is not given; it is used without conversion', ID)
                        src = 'User defined (per 1.73 m2, not converted)';
                    end
                elseif currentUnit == "ml/min"
                    src = 'User defined';
                else
                    error('Glomerular Filtration rate must be provided in mL/min/1.73m^2 or mL/min');
                end
                IndividualParameters.GlomerularFiltrationRate = GFR;
            end
            paramSource.GlomerularFiltrationRate = src; % end of adding user provided inputs
        
        else  % If using a structure, check sex and load the correct model
            if IndividualParametersP.sex  == "male"
                WBMcurrent = maleWBM;
            else
                WBMcurrent = femaleWBM;
            end
            % Update the structure with the user defined inputs
            IndividualParameters = IndividualParametersP;
            ID = IndividualParameters.ID;
        end
        
        %% Step 4: Conditional calculations:
        % 1. Estimate blood volume
        if strcmp(IndividualParameters.sex, 'male') && ~isfield(IndividualParameters, 'BloodVolume')
            IndividualParameters.BloodVolume = (0.3669 * (IndividualParameters.Height/100)^3 + 0.03219 * IndividualParameters.bodyWeight + 0.6041)*1000;
        elseif strcmp(IndividualParameters.sex, 'female')&& ~isfield(IndividualParameters, 'BloodVolume')
            IndividualParameters.BloodVolume = (0.3561 * (IndividualParameters.Height/100)^3 + 0.03308 * IndividualParameters.bodyWeight + 0.1833)*1000;
        end
        
            
            %% Step 5: Update organ weight and the biomass
            [organs,~,OrganWeightFract,IndividualParametersN] = calcOrganFract(WBMcurrent, IndividualParameters);
            [WBMcurrent] = adjustWholeBodyRxnCoeff(WBMcurrent, organs, OrganWeightFract);
            
            %% Step 6: Update constraints based on new physiological parameters and biomass
            iWBM = physiologicalConstraintsHMDBbased(WBMcurrent,IndividualParametersN);
            
            % Find indices where lower bounds exceed upper bounds
            invalidIdx = find(iWBM.lb > iWBM.ub);
            if ~isempty(invalidIdx)
                % Initialize a string for the warning message
                warningMsg = 'Physiological personalisation has caused invalid bounds for the following reactions\n';
                
                % Loop through each invalid index and accumulate the message
                for i = 1:length(invalidIdx)
                    warningMsg = [warningMsg, sprintf('%s (%s): lb = %.2f, ub = %.2f\n', ...
                        iWBM.rxns{invalidIdx(i)}, ...
                        iWBM.rxnNames{invalidIdx(i)}, ...
                        iWBM.lb(invalidIdx(i)), ...
                        iWBM.ub(invalidIdx(i)))];
                end
                
                % Display the warning with multiple lines
                fprintf(2, '%s', warningMsg);
                
            end
            fprintf(" > Physiological parameters incorporated in model for subject %d of %d\n", s, numModels);
            iWBM.SetupInfo.Status = 'personalised';
            iWBM.SetupInfo.IndividualParameters = IndividualParametersN;
    end
    
    %% Step 6.1: option to personalise using metabolomic data
    if personalisingMets
        % extract relevant data
        dataCurrentM = Data(s, :);
        warning('off', 'all')
        % Add on units from table properties
        dataCurrentM = [units; dataCurrentM];
        % delete empty rows need to get working or just use paramsPhysiology
        keepIndices = find(ismember(lower(dataCurrentM.Properties.VariableNames), lower(persMetabolites)));
        dataCurrentM = dataCurrentM(:, unique([1, keepIndices], 'stable'));
        dataCurrentM{3, 1} = "compartment";
        warning('on', 'all')
        
        % If persPhysiology was skipped, sex must be assigned and model
        % loaded
        if personalisingPhys == 0
            sex = lower(strtrim(string(Data{s, sexCol})));
            % Load the default parameters
            standardPhysiolDefaultParameters;
            IndividualParameters.sex = sex;
            if sex  == "male"
                iWBM = maleWBM;
            else
                iWBM = femaleWBM;
            end
            if any(strcmp(lower(Data.Properties.VariableNames), 'id'))
                idxID = find(strcmp(lower(Data.Properties.VariableNames),'id'));
                ID = Data{s, idxID};
                IndividualParameters.ID = ID;
                iWBM.ID = ID;
            end
            iWBM.SetupInfo.IndividualParameters = IndividualParameters;
        end
        
        % match every metabolite in persMetabolites to the
        % correct compartment in DataCurrentM
        for m = 1:size(persMetabolites, 1)
            met = persMetabolites{m, 1};
            comp = persMetabolites(m, 2);
            idxMet = find(strcmp(lower(dataCurrentM.Properties.VariableNames), lower(met)));
            dataCurrentM(3, idxMet) = comp;
        end

        % Apply changes
        [iWBM, ~, persParamMcurrent] = persWBMmetabolomics(sex, dataCurrentM, 'iWBM', iWBM);
        fprintf(" > Metabolomic data incorporated in model for subject %d of %d\n", s, numModels);
        
        % Find indices where lower bounds exceed upper bounds
        invalidIdx = find(iWBM.lb > iWBM.ub);
        if ~isempty(invalidIdx)
            % Collect the data into a table
            conflictingBounds = table;
            conflictingBounds.ID      = repmat({ID}, length(invalidIdx), 1);  % repeat ID for each row
            conflictingBounds.rxns    = iWBM.rxns(invalidIdx);
            conflictingBounds.rxnName = iWBM.rxnNames(invalidIdx);
            conflictingBounds.lb      = iWBM.lb(invalidIdx);
            conflictingBounds.ub      = iWBM.ub(invalidIdx);
            
            % Initialize a string for the warning message
            warningMsg = 'Metabolomic personalisation has caused invalid bounds for the following reactions:';
            
            % Loop through each invalid index and accumulate the message
            for i = 1:length(invalidIdx)
                warningMsg = [warningMsg, sprintf('\n%s (%s): lb = %.2f, ub = %.2f\n in model: %s', ...
                    iWBM.rxns{invalidIdx(i)}, ...
                    iWBM.rxnNames{invalidIdx(i)}, ...
                    iWBM.lb(invalidIdx(i)), ...
                    iWBM.ub(invalidIdx(i)), ...
                    ID)];  % Fixed the missing closing parenthesis here
            end
            
            % Display the warning with multiple lines
            fprintf(2, '%s\n', warningMsg);
        end
    end % end of personalising metabolites
    %% Step 7: Save the updated iWBM, controlWBM and personalisationOverview
    if exist('iWBM', 'var') && isstruct(iWBM)
        if personalisingPhys == 1 && personalisingMets == 1
            iWBM.status = 'iWBM personalised with physiological and metabolomic data\n';
        elseif personalisingPhys == 1
            iWBM.status = 'iWBM personalised with physiological data\n';
        elseif personalisingMets == 1
            iWBM.status = 'iWBM personalised with metabolomic data\n';
        else
            iWBM.status = 'iWBM not personalised\n';
        end
    end
    
    filename = fullfile(resPath, strcat('iWBM_', num2str(ID), '.mat'));
    % Open brain CO2 export (BBB_CO2[CSF]exp is capped at 0.015 mmol/day in the model files; see setBrainCO2Export)
    iWBM = tempRQFixes(setBrainCO2Export(iWBM));   % TEMPORARY: see tempRQFixes
    save(filename ,'-struct', 'iWBM');
    % Join physiological personalisation details together where personalising
    % for more than one model
    if personalisingPhys == 1
        fieldsToDelete = {'bloodFlowData', 'OrgansWeightsRefMan', 'OrgansWeights', 'bloodFlowPercCol', 'bloodFlowOrganCol'};
        IndividualParametersN = rmfield(IndividualParametersN, intersect(fieldsToDelete, fieldnames(IndividualParametersN)));
        persParamCurrent = struct2table(IndividualParametersN);
        if s == 1 && persParamsCheck == 0
            persParams = persParamCurrent;
        else
            persParams.ID = cellstr(persParams.ID);
            persParamCurrent.ID = cellstr(persParamCurrent.ID);
            persParams = [persParams; persParamCurrent];
        end
    end
    
    % Join metabolic personalisation details together where personalising
    % for more than one model
    if personalisingMets == 1
        if s == 1 && persParamsMCheck == 0
            persParamsM = persParamMcurrent;
        else
            persParamsM.ID = cellstr(persParamsM.ID);
            persParamMcurrent.ID = cellstr(persParamMcurrent.ID);
            % persParamsM.Properties.VariableNames = persParamMcurrent.Properties.VariableNames;
            persParamsM = [persParamsM; persParamMcurrent];
        end
    end 
    % Add diet to model
    factor = 1; % Percentage of the provided diet to be added.
    iWBM = setDietConstraints(iWBM, Diet, factor);

    
    if exist('conflictingBounds', 'var')
        conflictingBoundsAll = [conflictingBoundsAll; conflictingBounds];
    end

end % end of forloop for each model
 % If necessary, save
 if ~isempty(conflictingBoundsAll)
     writetable(conflictingBoundsAll, fullfile(resPath, 'conflictingBounds.xlsx'));
 end

%% Step 8: Diet and sanity check
% REMOVE MODELS WITH CONFLICTING BOUNDS
% infeasModels = unique(conflictingBoundsAll.ID);
% feasPaths = ~contain(resPath.name, infeasModels)
% resPathFeas = resPath(feasPaths);
[dietInfo, dietGrowthStats] = ensureWBMfeasibility(resPath, 'Diet', Diet, 'solver', solver);

if all(dietGrowthStats{:, 2} == true)
    disp("All models were found to be feasible on the given diet")
elseif any(dietGrowthStats{:, 3} == false)
    disp("Some models were not feasible on the given and some adjustments" + newline + ...
        "were made to ensure feasibility, the adjustments are stored in ...:dietGrowthStats in the same folder as your iWBMs")
elseif any(dietGrowthStats{:, 4} == false)
    disp("Some models were found that were not feasible on any diet,..." + newline + ...
        "they are listed in the file: dietGrowthStats in the same folder as your iWBMs")
end

if numModels > 0
    clear persParamCurrent persParamMCurrent dataCurrent missing
    if personalisingPhys == 1 && ~metadataStruct
        % Update some table headers for clarity
        oldNames = { ...
            'MConUrCreatinineMax', 'MConUrCreatinineMin', 'MConDefaultBc', ...
            'MConDefaultCSF', 'MConDefaultUrMax', 'MConDefaultUrMin'};
        newNames = { ...
            'Max conc of creatinine in the urine', ...
            'Min conc of creatinine in the urine', ...
            'Max conc of a metabolite in the blood plasma', ...
            'Max conc of a metabolite in the CSF', ...
            'Max conc of a metabolite in the urine', ...
            'Min conc of a metabolite in the urine'};
        
        for k = 1:numel(oldNames)
            i = strcmp(paramSource.Properties.VariableNames, oldNames{k});
            if any(i), paramSource.Properties.VariableNames{i} = newNames{k}; end
            
            j = strcmp(persParams.Properties.VariableNames, oldNames{k});
            if any(j), persParams.Properties.VariableNames{j} = newNames{k}; end
        end
        
        
        % Join descriptor row with the calculation detail of the parameter
        paramSourceC = [paramSource.Properties.VariableNames; table2cell(paramSource)];
        persParamsC = [persParams.Properties.VariableNames; table2cell(persParams)];
        % Check headers match (or reconcile manually if needed)
        % Here, just concatenate assuming same headers
        persParamsC = [paramSourceC; persParamsC(2:end,:)];  % skip second header rows
        
    end
    excelFilename = fullfile(resPath, 'persParameters.xlsx');
    %% Save an excel file with a summary of all changes made to all models
    if personalisingPhys == 1 && personalisingMets == 1
        writecell(persParamsC, excelFilename, 'Sheet', 'PhysiologicalParameters');
        writetable(persParamsM, excelFilename, 'Sheet', 'MetabolomicParameters');
    elseif personalisingPhys == 1 && ~metadataStruct
        writecell(persParamsC, excelFilename, 'Sheet', 'PhysiologicalParameters');
    elseif personalisingMets == 1
        writetable(persParamsM, excelFilename, 'Sheet', 'MetabolomicParameters');
    end
    
end
% assign output for persParams
if exist('persParamsC', 'var') && exist('persParamsM', 'var')
    persParams = struct('PhysiologicalParams', persParamsC,'MetabolomicParams', persParamsM);
elseif exist('persParamsC', 'var')
    persParams = persParamsC;
elseif exist('persParamsM', 'var')
    persParams = persParamsM;
else
    persParams = {};
end
end

function n = normName(n)
% Lower case without spaces and underscores, to match parameter names
n = lower(erase(string(n), {' ', '_'}));
end

function [v, unit, source] = readParam(dataCurrent, aliases)
% Value (row 2) and unit (row 1) of one parameter for the current subject.
% v is NaN if no column matches the aliases or if the value is missing or
% not numeric; source is then 'Default' or 'Default (missing)'.
idx = find(ismember(normName(dataCurrent.Properties.VariableNames), normName(aliases)));
if numel(idx) > 1
    error('More than one column header in the metadata contains the parameter %s!', aliases{1})
end
v = NaN;
unit = "";
source = 'Default';
if ~isempty(idx)
    x = dataCurrent{2, idx};
    if iscell(x)
        x = x{1};
    end
    if ischar(x) || isstring(x)
        x = str2double(x);
    end
    if isnumeric(x) && isscalar(x)
        v = double(x);
    end
    unit = lower(erase(string(dataCurrent{1, idx}), ' '));
    source = 'Default (missing)';
end
end

function model = tempRQFixes(model)
% TEMPORARY (December 2026): corrections tested for the low respiratory quotient (RQ).
% To be evaluated, then moved into the model files or removed.
%
% 1. Faecal bicarbonate: stool contains almost no bicarbonate; total stool alkali is about
%    30-40 mmol/day, mostly organic anions (Rosner 2009, Practical Gastroenterology).
model = changeRxnBounds(model, 'Excretion_EX_hco3[fe]', 5, 'u');
% 2. Organ uptake of bicarbonate from blood is closed, except in organs that take it up in
%    the body: liver (urea synthesis), kidney (reabsorption), pancreas and stomach
%    (secretion into the gut). CO2 uptake from blood is already closed for most organs.
hco3 = ~cellfun(@isempty, regexp(model.rxns, '^\w+_EX_hco3\(e\)_\[bc\]$', 'once')) & ...
    ~startsWith(model.rxns, {'Liver_', 'Kidney_', 'Pancreas_', 'Stomach_'});
model.lb(hco3) = max(model.lb(hco3), 0);
% 3. Whole-body RQ of at least 0.7, the RQ of fat oxidation, the lowest of fuel oxidation;
%    measured RQ is 0.80-0.90 after an overnight fast (Miles-Chan et al. 2015, Int J Obes,
%    https://doi.org/10.1038/ijo.2015.29). CO2 out >= 0.7 x O2 in, with EX_o2[a] < 0 for uptake.
if ~isfield(model, 'ctrs') || ~any(strcmp(model.ctrs, 'wholeBodyRQmin'))
    model = addCOBRAConstraints(model, {'EX_co2[a]', 'EX_o2[a]'}, 0, 'c', [1 0.7], 'dsense', 'G', ...
        'ConstraintID', 'wholeBodyRQmin');
end
end
