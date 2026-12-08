% The COBRAToolbox: testPhysiologicalConstraintsHMDBbased.m
%
% Purpose:
%     - physiologicalConstraintsHMDBbased bounds the blood, cerebrospinal fluid (CSF) and urine
%       exchanges of a whole-body model from metabolite concentration ranges (the bundled HMDB
%       tables or direct input), organ plasma flows, the glomerular filtration rate and the
%       urinary creatinine, then (HMDB input only) applies a fixed set of literature constraints
%       (air, water, carbon dioxide, brain and heart ATP, glucose, alanine and glycerol fluxes of
%       muscle, liver, red blood cells, brain and adipocytes). Milk production is always closed.
%     - This test uses hand-built models with one reaction of every kind the function looks for
%       and hand-built physiological parameters, and checks every bound against values worked out
%       by hand from the formulas of the function. With c = 60*24/1e6 (uM x ml/min -> mmol/day):
%       blood uptake lb = -Cmax x plasma flow x c (plasma flow = blood-flow fraction x cardiac
%       output x (1 - hematocrit)); kidney ub = -Cmin x GFR x c (0 when Cmax < 50 uM) and
%       lb = -Cmax x GFR x c; CSF export lb = Cmin x CSF blood flow x c (0 unless Cmin >= 5 and
%       Cmax >= 50 uM) and ub = Cmax x CSF blood flow x c; urine lb = Cmin x creatinine(min) x
%       urine flow / 1e6 (same thresholds) and ub = Cmax x creatinine(max) x urine flow / 1e6,
%       creatinine converted from mg/dL to mmol/L (x 10 / 113.1179). HMDB values used (uM, urine
%       umol/mmol creatinine): blood glc_D 1100-20880, ala_L 143-629, urea 1766.2-10383,
%       tym 0-0.0137, no 0-2.4e-6, o2 2780-7780, glyc 2-632.4, co2 11100-28460; CSF glc_D
%       740-8690, urea 0-7640, na1 89692-153000; urine urea 6.579-38812.4, glc_D 0-942.7, na1
%       1863.49-37249.07.
%     - Covered: a man and a woman; blood-flow fractions given as quoted text, as numbers, empty,
%       or missing (1 % default) and the BBB flow (brain + spinal cord); the default
%       concentrations; the RBC_ metabolite fallback; the uptake floor of 1 nM; the hard-coded
%       exclusions; setDefault = 0; ExclMet; Type '' with input data; direct input for each
%       biofluid with numeric, quoted-text and cell concentrations; the literature constraints
%       both when they tighten the bounds and when they reset inverted bounds.
%     - ExclList (feature 20261208-133922-blocker-batch-a): a reaction in ExclList keeps the
%       bounds of the input model in every branch (blood, kidney, CSF, urine, milk, literature),
%       for HMDB and direct input, given as a column or row cell array or a character vector;
%       every other reaction gets the same bounds as without ExclList.
%
% Function under test:
%     src/analysis/wholeBody/PSCMToolbox/setConstraints/physiologicalConstraintsHMDBbased.m
%
% Tier (Constitution III-Coverage):
%     Tier 2 - model manipulation without a solver on hand-built models with the fields the
%     function reads (rxns, mets, S, lb, ub); no whole-body model is loaded.
%
% Coverage exemptions:
%     Measured with the MATLAB profiler (statements from mtree): the CodeCoveragePlugin of MATLAB
%     R2025a reports no executable line for this file (an empty <lines/>, also for an ASCII-only
%     copy), so run_coverage.sh records 0/0.
%     - 927-934, 936-937, 940, 942-947: inside "if 0" (line 922), the disabled muscle oxygen
%       constraint; never executed.
%     - 969, 978: unreachable; brain_weight is IndividualParameters.OrgansWeights(..., 2), indexed
%       with parentheses, so it is always a cell and only the iscell branch (lines 970-976) runs.
%
% Known defects documented (NOT tested, NOT fixed here):
%     - DEFECT: The help does not list the OrgansWeights field of IndividualParameters
%       SEVERITY: cosmetic
%       TRIGGER: IndividualParameters with every field the help lists (no OrgansWeights), a model
%                with the eight reactions of the literature constraints (Muscle_EX_glc_D(e)_[bc],
%                Muscle_EX_ala_L(e)_[bc], RBC_EX_glc_D(e)_[bc], Liver_EX_ala_L(e)_[bc],
%                Liver_EX_glc_D(e)_[bc], Adipocytes_EX_glyc(e)_[bc], Brain_EX_glc_D(e)_[csf],
%                Brain_EX_o2(e)_[csf]); physiologicalConstraintsHMDBbased(model,
%                IndividualParameters)
%       OBSERVED: MATLAB R2025a: error 'Unrecognized field name "OrgansWeights".' at line 967 (the
%                 brain weight of the brain oxygen constraint)
%       EXPECTED: the help lists OrgansWeights (organ names in column 1, weights in g in column 2)
%                 among the fields of IndividualParameters
%       LINES: 19-38, 967
%     - DEFECT: The help gives the urine concentrations in uM; the code uses umol/mmol creatinine
%       SEVERITY: cosmetic
%       TRIGGER: a model with EX_xyz[u] (xyz[u] ->, bounds -1000/1000, xyz not in the HMDB urine
%                table); IndividualParameters with MConDefaultUrMax 20, MConDefaultUrMin 0,
%                MConUrCreatinineMax 1.2, UrFlowRate 2000; physiologicalConstraintsHMDBbased(model,
%                IndividualParameters)
%       OBSERVED: the upper bound is 20 x 0.10608 x 2000 / 1e6 = 0.004243 mmol/day: the default
%                 (like the HMDB urine table and direct urine input) is multiplied by the
%                 creatinine concentration in mmol/L (1.2 mg/dL x 10 / 113.1179), i.e. read as
%                 umol/mmol creatinine; the help says "Metabolite concentrations are given in uM"
%                 and MConDefaultUrMax/MConDefaultUrMin "(uM)", which would give 20 x 2000 / 1e6 =
%                 0.04 mmol/day
%       EXPECTED: the help gives urine concentrations in umol/mmol creatinine
%       LINES: 3, 32-33, 688-690
%     - DEFECT: A model without one of the literature-constraint reactions stops with an error
%       SEVERITY: limitation
%       TRIGGER: a model with the reactions Liver_EX_xyz(e)_[bc], Kidney_EX_xyz(e)_[bc] and
%                EX_urea[u] only (bounds -1000/1000); IndividualParameters as in the fixture of
%                this test; physiologicalConstraintsHMDBbased(model, IndividualParameters) (HMDB
%                input)
%       OBSERVED: MATLAB R2025a: error "Operands to the logical AND (&&) and OR (||) operators
%                 must be convertible to logical scalar values" at line 890: the bounds of
%                 Muscle_EX_glc_D(e)_[bc], absent from the model, are empty; the same holds for
%                 each of the eight literature reactions
%       EXPECTED: the literature constraint of a reaction the model does not have is skipped (as
%                 changeRxnBounds does for the air and water reactions), or the help states that
%                 the model must contain the eight reactions
%       LINES: 890, 901, 915, 957, 982, 998, 1010, 1024
%
% Authors:
%     - Generated for feature 20261113-142115-test-backfill-tiers, 2026-11-16 (quarantined).
%     - Written for feature 20261208-133922-blocker-batch-a, 2026-12-08 (the ExclList defect
%       found on 2026-11-16 is fixed).

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testPhysiologicalConstraintsHMDBbased'));
cd(fileDir);

% declare the requirements of this test. A Tier 2 test needs no solver, MATLAB toolbox
% or particular operating system, so none is listed; the call is the standard opening
% of a COBRA test and the place where a requirement would be added later
prepareTest();

% uM x ml/min -> mmol/day: (C / 1000 mmol/L) x (flow x 60 x 24 / 1000 L/day)
c = 60 * 24 / 1e6;
% urinary creatinine (mg/dL -> mmol/L) of the fixture parameters
creatMin = 0.5 * 10 / 113.1179;
creatMax = 1.2 * 10 / 113.1179;
% literature fluxes (mmol/day) for a body weight of 65 kg: mg/min x 60 x 24 / molecular weight
mAla = 12.5 * 1440 / 89.09;     % muscle alanine secretion = liver alanine uptake
mRbcGlc = 25 * 1440 / 180.16;   % red blood cell glucose uptake
mBrainGlc = 80 * 1440 / 180.16; % brain glucose uptake
mLiverGlc = 130 * 1440 / 180.16;% liver glucose secretion
mGlyc = 12 * 1440 / 92.09;      % adipocyte glycerol secretion
brainO2 = 156 * 1440 * 1400 / 100 / 1000; % brain oxygen uptake, brain weight 1400 g

%% fixture: parameters of a man and a woman
ipMale = wbParameters('male');
ipFemale = wbParameters('female');
% plasma flows (ml/min), cardiac output 5000 ml/min, hematocrit 0.4: man
pfLiver = 0.25 * 5000 * 0.6;          % '"0.25"' quoted text
pfMuscle = 0.17 * 5000 * 0.6;         % 0.17 numeric
pfDefault = 0.01 * 5000 * 0.6;        % Heart '""' (empty) and organs without a row: 1 %
pfBBB = (0.12 + 0.02) * 5000 * 0.6;   % brain + spinal cord
gfr = 100 * c;                        % glomerular filtration, 100 ml/min
csf = 0.5 * c;                        % CSF blood flow, 0.5 ml/min
uf = 2000 / 1e6;                      % urine flow 2000 ml/day, uM-like units -> mmol/day

%% fixture: model of a man, one reaction of every kind
defs = [
    % blood exchanges (Organ_met[e] <=> met[bc])
    bcEx('Liver', 'xyz')       % not in the HMDB table: default 20 uM
    bcEx('Liver', 'tym')       % Cmax 0.0137 uM
    bcEx('Liver', 'no')        % Cmax 2.4e-6 uM, below the 1 nM floor
    bcEx('Liver', 'ala_L')     % literature constraint
    bcEx('Liver', 'glc_D')     % literature constraint
    {'Liver_EX_abc(e)_[bc]', {'Liver_abc[e]'}, -1, -1000, 1000} % no [bc] metabolite
    bcEx('Muscle', 'glc_D')    % literature constraint
    bcEx('Muscle', 'ala_L')    % literature constraint
    bcEx('Muscle', 'urea', 0)  % lower bound 0: no uptake to bound
    bcEx('Heart', 'glyc')      % empty blood-flow fraction
    bcEx('Heart', 'h2o')       % water is never bounded here
    bcEx('Lung', 'glyc')       % organ without a blood-flow row
    {'RBC_EX_o2(e)_[bc]', {'RBC_o2[e]'; 'RBC_o2[bc]'}, [-1; 1], -1000, 1000} % RBC_ fallback
    bcEx('RBC', 'glc_D')       % literature constraint
    bcEx('Adipocytes', 'glyc') % literature constraint
    {'BBB_GLC_D[CSF]upt', {'glc_D[csf]'; 'glc_D[bc]'}, [-1; 1], -1000, 1000}
    {'BBB_NH4[CSF]upt', {'nh4[csf]'; 'nh4[bc]'}, [-1; 1], -1000, 1000} % hard-coded exclusion
    {'BBB_H2O[CSF]upt', {'h2o[csf]'; 'h2o[bc]'}, [-1; 1], -1000, 1000} % water: not bounded
    bcEx('Heart', 'co2')
    bcEx('Liver', 'co2')
    bcEx('Lung', 'co2')
    % kidney exchanges
    bcEx('Kidney', 'glc_D')
    bcEx('Kidney', 'ala_L')
    bcEx('Kidney', 'tym')      % Cmax < 50 uM
    bcEx('Kidney', 'xyz')      % default range 0-20 uM
    bcEx('Kidney', 'urea')     % hard-coded kidney exclusion
    bcEx('Kidney', 'co2')
    % CSF exports (met[csf] <=> met[bc])
    {'BBB_GLC_D[CSF]exp', {'glc_D[csf]'; 'glc_D[bc]'}, [-1; 1], -1000, 1000}
    {'BBB_UREA[CSF]exp', {'urea[csf]'; 'urea[bc]'}, [-1; 1], -1000, 1000} % Cmin 0
    {'BBB_NA1[CSF]exp', {'na1[csf]'; 'na1[bc]'}, [-1; 1], -1000, 1000}   % hard-coded exclusion
    {'BBB_XYZ[CSF]exp', {'xyz[csf]'; 'xyz[bc]'}, [-1; 1], -1000, 1000}   % default 0-20 uM
    {'BBB_ABC[CSF]exp', {'abc[bc]'}, 1, -1000, 1000}                     % no [csf] metabolite
    % urine exchanges (met[u] ->)
    {'EX_urea[u]', {'urea[u]'}, -1, -1000, 1000}
    {'EX_glc_D[u]', {'glc_D[u]'}, -1, -1000, 1000} % Cmin 0
    {'EX_na1[u]', {'na1[u]'}, -1, -1000, 1000}     % hard-coded exclusion
    {'EX_xyz[u]', {'xyz[u]'}, -1, -1000, 1000}     % default 0-20
    {'EX_abc[u]', {'abc[u]'}, -1, -1000, 0}        % upper bound 0: not bounded
    {'EX_def[u]', {'def[u]'}, 1, -1000, 1000}      % no consumed metabolite
    % milk, air, water, ATP and the brain exchanges of the literature constraints
    {'Breast_EX_lcts(miB)_[mi]', {'Breast_lcts[e]'; 'lcts[mi]'}, [-1; 1], -1000, 1000}
    {'EX_o2[a]', {'o2[a]'}, -1, -1e5, 1e5}
    {'EX_co2[a]', {'co2[a]'}, -1, -1e5, 1e5}
    {'EX_h2o[a]', {'h2o[a]'}, -1, -1e5, 1e5}
    {'EX_h2o[sw]', {'h2o[sw]'}, -1, -1e5, 1e5}
    {'EX_h2o[u]', {'h2o[u]'}, -1, 0, 1e5}
    {'Excretion_EX_h2o[fe]', {'h2o[fe]'}, -1, -1e5, 1e5}
    {'Gall_H2Ot[bdG]', {'h2o[bdG]'}, -1, -1e5, 1e5}
    {'Liver_H2Ot[bdL]', {'h2o[bdL]'}, -1, -1e5, 1e5}
    {'Brain_DM_atp_c_', {'Brain_atp[c]'}, -1, 10, 1e5}
    {'Heart_DM_atp_c_', {'Heart_atp[c]'}, -1, 0, 1e5}
    {'Brain_EX_glc_D(e)_[csf]', {'Brain_glc_D[e]'; 'glc_D[csf]'}, [-1; 1], -1000, 1000}
    {'Brain_EX_o2(e)_[csf]', {'Brain_o2[e]'; 'o2[csf]'}, [-1; 1], -10000, 1000}
    {'Brain_EX_co2(e)_[csf]', {'Brain_co2[e]'; 'co2[csf]'}, [-1; 1], -1000, 1000}
    ];
modelA = wbModel(defs);

%% HMDB input, man, default call: every branch and the literature constraints
rA = physiologicalConstraintsHMDBbased(modelA, ipMale);
% general blood branch: lb = -Cmax x plasma flow x c, upper bounds unchanged
assertBounds(rA, 'Liver_EX_xyz(e)_[bc]', -20 * pfLiver * c, 1000);
assertBounds(rA, 'Liver_EX_tym(e)_[bc]', -0.0137 * pfLiver * c, 1000);
% below 1 nM the uptake is computed with 1 nM
assertBounds(rA, 'Liver_EX_no(e)_[bc]', -1e-3 * pfLiver * c, 1000);
assertBounds(rA, 'Liver_EX_abc(e)_[bc]', -1000, 1000);
assertBounds(rA, 'Muscle_EX_urea(e)_[bc]', 0, 1000);
assertBounds(rA, 'Heart_EX_glyc(e)_[bc]', -632.4 * pfDefault * c, 1000);
assertBounds(rA, 'Heart_EX_h2o(e)_[bc]', -1000, 1000);
assertBounds(rA, 'Lung_EX_glyc(e)_[bc]', -632.4 * pfDefault * c, 1000);
% o2 of the red blood cells is found as RBC_o2[bc]
assertBounds(rA, 'RBC_EX_o2(e)_[bc]', -7780 * pfDefault * c, 1000);
assertBounds(rA, 'BBB_GLC_D[CSF]upt', -20880 * pfBBB * c, 1000);
assertBounds(rA, 'BBB_NH4[CSF]upt', -1000, 1000);
assertBounds(rA, 'BBB_H2O[CSF]upt', -1000, 1000);
% kidney: ub from Cmin (0 when Cmax < 50 uM or hard-coded), lb from Cmax, both with the GFR
assertBounds(rA, 'Kidney_EX_glc_D(e)_[bc]', -20880 * gfr, -1100 * gfr);
assertBounds(rA, 'Kidney_EX_ala_L(e)_[bc]', -629 * gfr, -143 * gfr);
assertBounds(rA, 'Kidney_EX_tym(e)_[bc]', -0.0137 * gfr, 0);
assertBounds(rA, 'Kidney_EX_xyz(e)_[bc]', -20 * gfr, 0);
assertBounds(rA, 'Kidney_EX_urea(e)_[bc]', -10383 * gfr, 0);
% CSF exports: lb from Cmin (0 below the thresholds or hard-coded), ub from Cmax
assertBounds(rA, 'BBB_GLC_D[CSF]exp', 740 * csf, 8690 * csf);
assertBounds(rA, 'BBB_UREA[CSF]exp', 0, 7640 * csf);
assertBounds(rA, 'BBB_NA1[CSF]exp', 0, 153000 * csf);
assertBounds(rA, 'BBB_XYZ[CSF]exp', 0, 20 * csf);
assertBounds(rA, 'BBB_ABC[CSF]exp', -1000, 1000);
% urine: lb from Cmin and the minimum creatinine, ub from Cmax and the maximum creatinine
assertBounds(rA, 'EX_urea[u]', 6.579 * creatMin * uf, 38812.4 * creatMax * uf);
assertBounds(rA, 'EX_glc_D[u]', 0, 942.7 * creatMax * uf);
assertBounds(rA, 'EX_na1[u]', 0, 37249.07 * creatMax * uf);
assertBounds(rA, 'EX_xyz[u]', 0, 20 * creatMax * uf);
assertBounds(rA, 'EX_abc[u]', -1000, 0);
assertBounds(rA, 'EX_def[u]', -1000, 1000);
% milk is closed; air, water and ATP get the fixed literature values
assertBounds(rA, 'Breast_EX_lcts(miB)_[mi]', 0, 0);
assertBounds(rA, 'EX_o2[a]', -25000, -15000);
assertBounds(rA, 'EX_co2[a]', 15000 * 0.8, 25000);
assertBounds(rA, 'EX_h2o[a]', 47182 * 0.8, 47182 * 1.2);
assertBounds(rA, 'EX_h2o[sw]', 36080 * 0.8, 36080 * 1.2);
assertBounds(rA, 'EX_h2o[u]', 77711 * 0.8, 77711 * 1.2);
assertBounds(rA, 'Excretion_EX_h2o[fe]', 5550 * 0.8, 5550 * 1.2);
assertBounds(rA, 'Gall_H2Ot[bdG]', -1e5, 1000);
assertBounds(rA, 'Liver_H2Ot[bdL]', -1e5, 1000);
assertBounds(rA, 'Brain_DM_atp_c_', 0, 1e5);
assertBounds(rA, 'Heart_DM_atp_c_', 6000, 1e5);
% carbon dioxide: no uptake from blood, except brain, liver, lung and kidney (10000)
assertBounds(rA, 'Heart_EX_co2(e)_[bc]', 0, 1000);
assertBounds(rA, 'Liver_EX_co2(e)_[bc]', -10000, 1000);
assertBounds(rA, 'Lung_EX_co2(e)_[bc]', -10000, 1000);
assertBounds(rA, 'Kidney_EX_co2(e)_[bc]', -10000, -11100 * gfr);
assertBounds(rA, 'Brain_EX_co2(e)_[csf]', -10000, 1000);
% literature constraints that tighten the bounds set above
assertBounds(rA, 'Muscle_EX_glc_D(e)_[bc]', -20880 * pfMuscle * c, -10);
assertBounds(rA, 'Muscle_EX_ala_L(e)_[bc]', 0.8 * mAla, 1.2 * mAla);
assertBounds(rA, 'RBC_EX_glc_D(e)_[bc]', -1.2 * mRbcGlc, -0.8 * mRbcGlc);
assertBounds(rA, 'Brain_EX_glc_D(e)_[csf]', -1.2 * mBrainGlc, -0.8 * mBrainGlc);
assertBounds(rA, 'Brain_EX_o2(e)_[csf]', -1.2 * brainO2, -0.7 * brainO2);
assertBounds(rA, 'Liver_EX_ala_L(e)_[bc]', -1.2 * mAla, -0.8 * mAla);
assertBounds(rA, 'Liver_EX_glc_D(e)_[bc]', 0.8 * mLiverGlc, 1.2 * mLiverGlc);
assertBounds(rA, 'Adipocytes_EX_glyc(e)_[bc]', -632.4 * pfDefault * c, 1.2 * mGlyc);
% nothing else of the model changes
assert(isequal(rA.S, modelA.S) && isequal(rA.rxns, modelA.rxns) && isequal(rA.mets, modelA.mets));

%% HMDB input, woman: female blood flows; literature constraints reset inverted bounds
% literature reactions with inverted bounds (lb 5 > ub 1), untouched by the blood branch
lit = {'Muscle_EX_glc_D(e)_[bc]', 'Muscle_EX_ala_L(e)_[bc]', 'RBC_EX_glc_D(e)_[bc]', ...
    'Liver_EX_ala_L(e)_[bc]', 'Liver_EX_glc_D(e)_[bc]', 'Adipocytes_EX_glyc(e)_[bc]'};
defsB = cell(0, 5);
for k = 1:numel(lit)
    defsB(end + 1, :) = {lit{k}, {[lit{k} '_e']; [lit{k} '_bc']}, [-1; 1], 5, 1}; %#ok<SAGROW>
end
defsB = [defsB
    {'Brain_EX_glc_D(e)_[csf]', {'Brain_glc_D[e]'; 'glc_D[csf]'}, [-1; 1], 5, 1}
    {'Brain_EX_o2(e)_[csf]', {'Brain_o2[e]'; 'o2[csf]'}, [-1; 1], 5, 1}
    bcEx('Liver', 'xyz')
    bcEx('Muscle', 'xyz')
    {'BBB_XYZ[CSF]upt', {'xyz[csf]'; 'xyz[bc]'}, [-1; 1], -1000, 1000}];
modelB = wbModel(defsB);
rB = physiologicalConstraintsHMDBbased(modelB, ipFemale);
% female plasma flows: liver '"0.27"', muscle 0.12, BBB brain 0.11 + spinal cord '"0.04"'
assertBounds(rB, 'Liver_EX_xyz(e)_[bc]', -20 * 0.27 * 3000 * c, 1000);
assertBounds(rB, 'Muscle_EX_xyz(e)_[bc]', -20 * 0.12 * 3000 * c, 1000);
assertBounds(rB, 'BBB_XYZ[CSF]upt', -20 * 0.15 * 3000 * c, 1000);
% an inverted range is reset: the upper bound to 0 for uptakes, the lower bound to 0 for secretions
assertBounds(rB, 'Muscle_EX_glc_D(e)_[bc]', 5, 0);
assertBounds(rB, 'Muscle_EX_ala_L(e)_[bc]', 0, 1);
assertBounds(rB, 'RBC_EX_glc_D(e)_[bc]', 5, 0);
assertBounds(rB, 'Brain_EX_glc_D(e)_[csf]', 5, 0);
assertBounds(rB, 'Brain_EX_o2(e)_[csf]', 5, 0);
assertBounds(rB, 'Liver_EX_ala_L(e)_[bc]', 5, 0);
assertBounds(rB, 'Liver_EX_glc_D(e)_[bc]', 0, 1);
assertBounds(rB, 'Adipocytes_EX_glyc(e)_[bc]', 0, 1);

%% setDefault = 0: blood metabolites without data keep their bounds, nothing else changes
rD = physiologicalConstraintsHMDBbased(modelA, ipMale, '', 'HMDB', {}, 'all', 0);
assertBounds(rD, 'Liver_EX_xyz(e)_[bc]', -1000, 1000);
assert(isequal(changed(rD, rA), {'Liver_EX_xyz(e)_[bc]'}));

%% ExclMet: the blood exchanges of the listed metabolites keep their bounds
rM = physiologicalConstraintsHMDBbased(modelA, ipMale, '', 'HMDB', {}, 'all', 1, 1, {'_xyz(', '_glyc('});
for rxn = {'Liver_EX_xyz(e)_[bc]', 'Kidney_EX_xyz(e)_[bc]', 'Heart_EX_glyc(e)_[bc]', 'Lung_EX_glyc(e)_[bc]'}
    assertBounds(rM, rxn{1}, -1000, 1000);
end
% the literature constraint still applies to adipocyte glycerol
assertBounds(rM, 'Adipocytes_EX_glyc(e)_[bc]', -1000, 1.2 * mGlyc);
assert(isequal(sort(changed(rM, rA)), sort({'Liver_EX_xyz(e)_[bc]'; 'Kidney_EX_xyz(e)_[bc]'; ...
    'Heart_EX_glyc(e)_[bc]'; 'Lung_EX_glyc(e)_[bc]'; 'Adipocytes_EX_glyc(e)_[bc]'})));

%% Type '' with input data: the HMDB tables are used for every biofluid
rT = physiologicalConstraintsHMDBbased(modelA, ipMale, '', '', {'glc_D', 1, 2}, 'bc');
assert(isequal(rT.lb, rA.lb) && isequal(rT.ub, rA.ub));

%% direct input, blood: numeric, quoted-text and cell concentrations; no literature constraints
dataBc = {'glc_D', 4000, 6000; 'ala_L', '"300"', '"500"'; 'urea', {'1000'}, {'2000'}};
rBc = physiologicalConstraintsHMDBbased(modelA, ipMale, '', 'direct', dataBc, 'bc');
assertBounds(rBc, 'Liver_EX_glc_D(e)_[bc]', -6000 * pfLiver * c, 1000);
assertBounds(rBc, 'Liver_EX_ala_L(e)_[bc]', -500 * pfLiver * c, 1000);
assertBounds(rBc, 'Muscle_EX_glc_D(e)_[bc]', -6000 * pfMuscle * c, 1000);
assertBounds(rBc, 'Muscle_EX_ala_L(e)_[bc]', -500 * pfMuscle * c, 1000);
assertBounds(rBc, 'RBC_EX_glc_D(e)_[bc]', -6000 * pfDefault * c, 1000);
assertBounds(rBc, 'BBB_GLC_D[CSF]upt', -6000 * pfBBB * c, 1000);
% kidney: the secretion bound is set whatever the concentration (direct input)
assertBounds(rBc, 'Kidney_EX_glc_D(e)_[bc]', -6000 * gfr, -4000 * gfr);
assertBounds(rBc, 'Kidney_EX_ala_L(e)_[bc]', -500 * gfr, -300 * gfr);
assertBounds(rBc, 'Kidney_EX_urea(e)_[bc]', -2000 * gfr, 0);
assertBounds(rBc, 'Breast_EX_lcts(miB)_[mi]', 0, 0);
% metabolites without data (xyz, o2, ...), CSF, urine and the literature reactions keep their bounds
assert(isequal(sort(changed(rBc, modelA)), sort({'Liver_EX_glc_D(e)_[bc]'; ...
    'Liver_EX_ala_L(e)_[bc]'; 'Muscle_EX_glc_D(e)_[bc]'; 'Muscle_EX_ala_L(e)_[bc]'; ...
    'RBC_EX_glc_D(e)_[bc]'; 'BBB_GLC_D[CSF]upt'; 'Kidney_EX_glc_D(e)_[bc]'; ...
    'Kidney_EX_ala_L(e)_[bc]'; 'Kidney_EX_urea(e)_[bc]'; 'Breast_EX_lcts(miB)_[mi]'})));

%% direct input, CSF: the lower bound is set whatever the concentration
dataCsf = {'glc_D', 4000, 6000; 'urea', '"10"', '"20"'; 'na1', {'100'}, {'200'}};
rCsf = physiologicalConstraintsHMDBbased(modelA, ipMale, '', 'direct', dataCsf, 'csf');
assertBounds(rCsf, 'BBB_GLC_D[CSF]exp', 4000 * csf, 6000 * csf);
assertBounds(rCsf, 'BBB_UREA[CSF]exp', 10 * csf, 20 * csf);
assertBounds(rCsf, 'BBB_NA1[CSF]exp', 100 * csf, 200 * csf);
assert(isequal(sort(changed(rCsf, modelA)), sort({'BBB_GLC_D[CSF]exp'; 'BBB_UREA[CSF]exp'; ...
    'BBB_NA1[CSF]exp'; 'Breast_EX_lcts(miB)_[mi]'})));

%% direct input, urine: the lower bound is set whatever the concentration, except hard-coded
dataU = {'urea', 10, 20; 'na1', '"5"', '"6"'; 'glc_D', {'1'}, {'2'}};
rU = physiologicalConstraintsHMDBbased(modelA, ipMale, '', 'direct', dataU, 'u');
assertBounds(rU, 'EX_urea[u]', 10 * creatMin * uf, 20 * creatMax * uf);
assertBounds(rU, 'EX_na1[u]', 0, 6 * creatMax * uf);
assertBounds(rU, 'EX_glc_D[u]', 1 * creatMin * uf, 2 * creatMax * uf);
assert(isequal(sort(changed(rU, modelA)), sort({'EX_urea[u]'; 'EX_na1[u]'; 'EX_glc_D[u]'; ...
    'Breast_EX_lcts(miB)_[mi]'})));

%% ExclList: the listed reactions keep the bounds of the input model in every branch
% one reaction per branch: general blood, kidney, CSF, urine, blood + literature, milk, air
exclList = {'Liver_EX_xyz(e)_[bc]'; 'Kidney_EX_glc_D(e)_[bc]'; 'BBB_GLC_D[CSF]exp'; ...
    'EX_urea[u]'; 'Muscle_EX_glc_D(e)_[bc]'; 'Breast_EX_lcts(miB)_[mi]'; 'EX_o2[a]'};
rE = physiologicalConstraintsHMDBbased(modelA, ipMale, exclList);
[~, iE] = ismember(exclList, modelA.rxns);
assert(rE.lb(iE(1)) == -1000 && rE.ub(iE(1)) == 1000, ...
    'ExclList: Liver_EX_xyz(e)_[bc] received an updated bound in the blood branch');
assert(isequal(rE.lb(iE), modelA.lb(iE)) && isequal(rE.ub(iE), modelA.ub(iE)), ...
    'ExclList: a listed reaction received an updated bound');
% every other reaction gets the bounds of the call without ExclList
assert(isequal(sort(changed(rE, rA)), sort(exclList)));
% a row cell array and a character vector are lists too
rRow = physiologicalConstraintsHMDBbased(modelA, ipMale, exclList');
assert(isequal(rRow.lb, rE.lb) && isequal(rRow.ub, rE.ub));
rChar = physiologicalConstraintsHMDBbased(modelA, ipMale, 'Liver_EX_xyz(e)_[bc]');
assertBounds(rChar, 'Liver_EX_xyz(e)_[bc]', -1000, 1000);
assert(isequal(changed(rChar, rA), {'Liver_EX_xyz(e)_[bc]'}));
% direct input: blood, CSF (lower bound set whatever the concentration) and urine
rBcE = physiologicalConstraintsHMDBbased(modelA, ipMale, {'Liver_EX_glc_D(e)_[bc]'}, 'direct', dataBc, 'bc');
assertBounds(rBcE, 'Liver_EX_glc_D(e)_[bc]', -1000, 1000);
assert(isequal(changed(rBcE, rBc), {'Liver_EX_glc_D(e)_[bc]'}));
rCsfE = physiologicalConstraintsHMDBbased(modelA, ipMale, {'BBB_GLC_D[CSF]exp'}, 'direct', dataCsf, 'csf');
assertBounds(rCsfE, 'BBB_GLC_D[CSF]exp', -1000, 1000);
assert(isequal(changed(rCsfE, rCsf), {'BBB_GLC_D[CSF]exp'}));
rUE = physiologicalConstraintsHMDBbased(modelA, ipMale, {'EX_urea[u]'}, 'direct', dataU, 'u');
assertBounds(rUE, 'EX_urea[u]', -1000, 1000);
assert(isequal(changed(rUE, rU), {'EX_urea[u]'}));

% change the directory
cd(currentDir)

function ip = wbParameters(sex)
% hand-built physiological parameters (the fields the function reads)
ip = struct();
ip.sex = sex;
ip.CardiacOutput = 5000;           % ml/min
ip.Hematocrit = 0.4;
ip.GlomerularFiltrationRate = 100; % ml/min
ip.CSFFlowRate = 0.35;             % ml/min
ip.CSFBloodFlowRate = 0.5;         % ml/min
ip.UrFlowRate = 2000;              % ml/day
ip.bodyWeight = 65;                % kg
ip.MConDefaultBc = 20;
ip.MConDefaultCSF = 20;
ip.MConDefaultUrMax = 20;
ip.MConDefaultUrMin = 0;
ip.MConUrCreatinineMax = 1.2;      % mg/dL
ip.MConUrCreatinineMin = 0.5;      % mg/dL
% blood-flow fractions (man, woman) as quoted text, numbers or empty text
ip.bloodFlowData = {'Organ', 'Blood flow percentage', 'Blood flow percentage'
    'Liver', '"0.25"', '"0.27"'
    'Muscle', 0.17, 0.12
    'Kidney', '"0.2"', '"0.18"'
    'Heart', '""', '""'
    'Brain', '"0.12"', 0.11
    'Scord', 0.02, '"0.04"'};
ip.bloodFlowPercCol = [2 3];
ip.bloodFlowOrganCol = 1;
ip.OrgansWeights = {'Brain', 1400, 0.02; 'Muscle', 28000, 0.4};
end

function def = bcEx(organ, met, lb)
% blood exchange Organ_EX_met(e)_[bc]: Organ_met[e] <=> met[bc], bounds lb (default -1000) / 1000
if nargin < 3
    lb = -1000;
end
def = {sprintf('%s_EX_%s(e)_[bc]', organ, met), {sprintf('%s_%s[e]', organ, met); [met '[bc]']}, ...
    [-1; 1], lb, 1000};
end

function model = wbModel(defs)
% model from rows {reaction ID, metabolites, coefficients, lb, ub}
mets = {};
for k = 1:size(defs, 1)
    mets = [mets; defs{k, 2}(:)]; %#ok<AGROW>
end
mets = unique(mets, 'stable');
S = zeros(numel(mets), size(defs, 1));
for k = 1:size(defs, 1)
    [~, loc] = ismember(defs{k, 2}, mets);
    S(loc, k) = defs{k, 3};
end
model = struct('rxns', {defs(:, 1)}, 'mets', {mets}, 'S', sparse(S), ...
    'lb', cell2mat(defs(:, 4)), 'ub', cell2mat(defs(:, 5)));
end

function assertBounds(model, rxn, lb, ub)
% bounds of one reaction, within a relative tolerance of 1e-9 (rounding of the hand formulas)
k = find(strcmp(model.rxns, rxn));
assert(numel(k) == 1, sprintf('%s: not found once', rxn));
assert(abs(model.lb(k) - lb) <= 1e-9 * max(1, abs(lb)), sprintf('%s: lb %.10g, expected %.10g', rxn, model.lb(k), lb));
assert(abs(model.ub(k) - ub) <= 1e-9 * max(1, abs(ub)), sprintf('%s: ub %.10g, expected %.10g', rxn, model.ub(k), ub));
end

function rxns = changed(model, reference)
% reactions whose bounds differ between two models with the same reactions
rxns = model.rxns(model.lb ~= reference.lb | model.ub ~= reference.ub);
end
