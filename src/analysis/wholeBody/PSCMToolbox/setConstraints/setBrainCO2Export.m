function model = setBrainCO2Export(model, ub)
% Sets the export of CO2 from the cerebrospinal fluid (CSF) to blood.
%
% In Harvey and Harvetta the brain and spinal cord exchange metabolites only with the
% CSF, and CO2 reaches blood only through BBB_CO2[CSF]exp. physiologicalConstraintsHMDBbased
% limits this reaction to the amount carried by CSF bulk flow at a default concentration
% of 20 uM (0.015 mmol/day), as HMDB lists no CSF concentration for CO2. The human brain
% produces about 3 mol CO2/day (RQ about 1 [1]), which leaves across the blood-brain
% barrier into capillary blood [2]. This function sets the upper bound of BBB_CO2[CSF]exp.
% It is called by persWBM and setFastingConstraints until the model files carry the
% corrected bound.
%
% USAGE:
%
%    model = setBrainCO2Export(model)
%    model = setBrainCO2Export(model, ub)
%
% INPUTS:
%    model:   whole-body model
%
% OPTIONAL INPUTS:
%    ub:      upper bound of BBB_CO2[CSF]exp, mmol/day (default: the uptake capacity of
%             BBB_CO2[CSF]upt, so that CO2 crosses as freely out of the CSF as into it)
%
% OUTPUT:
%    model:   model with the new bound
%
% REFERENCES:
%    [1] Kety and Schmidt (1948) J Clin Invest. https://doi.org/10.1172/JCI101994
%    [2] Hladky and Barrand (2018) Fluids Barriers CNS. https://doi.org/10.1186/s12987-018-0113-6
%
% .. Author: - Anna Sheehy, 2026

if nargin < 2
    ub = -model.lb(strcmp(model.rxns, 'BBB_CO2[CSF]upt'));
end
model = changeRxnBounds(model, 'BBB_CO2[CSF]exp', ub, 'u');
end
