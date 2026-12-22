function model = setFastingConstraints(model, sex, varargin)
% Applies a fasted state (about one day without food) to a whole-body model.
%
% Closes dietary uptake and lets organ stores release (the stores of
% setFeedingFastingConstraints [1]), and adds the settings needed for a feasible fasted
% model: water and dietary ions stay available, phosphate uptake is open (the models
% have no bone, which holds about 85% of body phosphate [2]), hepatic glycogen can be
% released, the small intestine takes up choline from blood, and CO2 can leave the
% brain (setBrainCO2Export).
%
% USAGE:
%
%    model = setFastingConstraints(model, sex)
%    model = setFastingConstraints(model, sex, 'aaRelease', 20)
%
% INPUTS:
%    model:      whole-body model (Harvey or Harvetta)
%    sex:        'male' or 'female'
%
% OPTIONAL INPUTS (name-value):
%    aaRelease:  release limit of each amino-acid store, mmol/day (default 40: the
%                smallest value at which Harvetta met the resting brain ATP demand while
%                brain CO2 export was capped; to be replaced by a measured value)
%    glycogen:   hepatic glycogen release limit, mmol/day (default 969 male, 754
%                female; above the glycogen content of a fed liver, 6-8% of its
%                weight [3])
%    choline:    intestinal choline uptake from blood, mmol/day (default 2 male, 6
%                female; smallest values for a feasible model)
%    ionCaps:    n x 2 cell {reaction, lower bound} for water and dietary ions
%                (default: freely available, -1e6)
%
% OUTPUT:
%    model:      fasted model; the values used are in model.SetupInfo.FastingParams
%
% REFERENCES:
%    [1] Thiele et al. (2020) Mol Syst Biol. https://doi.org/10.15252/msb.20198982
%    [2] Goretti Penido and Alon (2012) Pediatr Nephrol. https://doi.org/10.1007/s00467-012-2175-z
%    [3] Prats et al. (2018) J Biol Chem. https://doi.org/10.1074/jbc.R117.802843
%
% .. Author: - Anna Sheehy, 2026

ions = strcat('Diet_EX_', {'h2o'; 'na1'; 'k'; 'cl'; 'so4'; 'zn2'; 'ca2'; 'cu2'; 'mn2'; 'fe2'; 'fe3'}, '[d]');
p = inputParser;
p.addParameter('aaRelease', 40, @isnumeric);
p.addParameter('glycogen', [], @isnumeric);
p.addParameter('choline', [], @isnumeric);
p.addParameter('ionCaps', [ions, num2cell(-1e6 * ones(numel(ions), 1))], @iscell);
p.parse(varargin{:});
opt = p.Results;
male = strcmpi(sex, 'male');
if isempty(opt.glycogen), opt.glycogen = 969 * male + 754 * ~male; end
if isempty(opt.choline), opt.choline = 2 * male + 6 * ~male; end

% stores that can release when fasting (as in setFeedingFastingConstraints [1])
aa = {'his_L'; 'ile_L'; 'leu_L'; 'lys_L'; 'met_L'; 'phe_L'; 'thr_L'; 'trp_L'; 'val_L'; 'ala_L'; 'arg_L'; ...
    'asn_L'; 'asp_L'; 'cys_L'; 'gln_L'; 'glu_L'; 'pro_L'; 'ser_L'; 'tyr_L'; 'gly'};
liver = {'nad'; 'nadp'; 'fad'; 'thmtp'; 'pydam'; 'pydx'; 'pydxn'; 'coa'; 'thf'; 'btn'; 'retinol'; 'retfa'; ...
    '11_cis_retfa'; '9_cis_retfa'; '25hvitd2'; 'vitd3'; 'avite1'; 'avite2'; 'chol'; 'fe3'; 'phyQ'; 'glygn2'};
adipose = {'25hvitd2'; 'vitd3'; 'avite1'; 'avite2'; 'phyQ'; 'hdca'; 'tmndnc'; 'lnlc'; 'tag_hs'; 'c226coa'; ...
    'doco13ecoa'; 'lnlccoa'; 'lnlncacoa'; 'lnlncgcoa'; 'odecoa'; 'pmtcoa'; 'stcoa'; 'tmndnccoa'};
stores = [strcat('Liver_sink_', liver, '(c)'); strcat('Kidney_sink_', {'ascb_L'; 'chol'}, '(c)'); ...
    strcat('Muscle_sink_', [{'thmpp'; '25hvitd2'; 'vitd3'; 'chol'; 'glygn2'}; aa], '(c)'); ...
    strcat('Adipocytes_sink_', adipose, '(c)'); {'Retina_sink_crvnc(c)'; 'Heart_sink_chol(c)'; ...
    'Brain_sink_crvnc(c)'; 'Brain_sink_chol(c)'; 'RBC_sink_glygn2(c)'; 'Skin_sink_vitd3(c)'}];

% all other sinks and demands closed for release, gut lumen sinks limited to 10 mmol/day,
% diet closed, stores released up to aaRelease
keep = contains(model.rxns, {'sink_pre_prot(r)', 'sink_Ser_Gly_Ala_X_Gly(r)', 'sink_5hpet(c)'});
if isfield(model, 'Microbiota'), keep = keep | model.Microbiota(:) ~= 0; end   % microbial sinks unchanged
model.lb(contains(model.rxns, 'sink_') & ~keep) = 0;
model.lb(startsWith(model.rxns, 'sink_')) = -10;
model.lb(contains(model.rxns, 'DM_')) = 0;
diet = startsWith(model.rxns, {'Diet_EX_', 'Diet_Ex_'});
model.lb(diet) = 0;
model.ub(diet) = 0;
inStores = ismember(model.rxns, stores);
model.lb(inStores) = -opt.aaRelease;
model.ub(inStores) = 0;

model = changeRxnBounds(model, opt.ionCaps(:, 1), cell2mat(opt.ionCaps(:, 2)), 'l');
model = changeRxnBounds(model, 'Diet_EX_pi[d]', -1e6, 'l');
model = changeRxnBounds(model, 'Liver_sink_glygn2(c)', -opt.glycogen, 'l');
model = changeRxnBounds(model, 'Liver_sink_glygn2(c)', 0, 'u');
model = changeRxnBounds(model, 'sIEC_EX_chol(e)_[bc]', -opt.choline, 'l');
model = setBrainCO2Export(model);   % the model files cap brain CO2 export at 0.015 mmol/day
model.SetupInfo.FeedingStatus = 'fasting';
model.SetupInfo.FastingParams = opt;
end
