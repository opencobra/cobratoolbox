function model = setBMRConditions(model, brainATP, heartATP)
% Sets the resting conditions of the basal metabolic flux method [1].
%
% Fixes whole-body maintenance (Whole_body_objective_rxn) to one day and sets the
% minimum ATP hydrolysis of the brain (Brain_DM_atp_c_) and heart (Heart_DM_atp_c_).
%
% USAGE:
%
%    model = setBMRConditions(model)
%    model = setBMRConditions(model, brainATP, heartATP)
%
% INPUTS:
%    model:      whole-body model
%
% OPTIONAL INPUTS:
%    brainATP:   minimum brain ATP hydrolysis, mmol/day (default 3500 [1]; [] = unchanged)
%    heartATP:   minimum heart ATP hydrolysis, mmol/day (default 1000 [1]; [] = unchanged)
%
% OUTPUT:
%    model:      model with the resting conditions
%
% REFERENCES:
%    [1] Thiele et al. (2020) Mol Syst Biol. https://doi.org/10.15252/msb.20198982
%        (values from the accompanying code, MethodSection3)
%
% .. Author: - Anna Sheehy, 2026

if nargin < 2, brainATP = 3500; end
if nargin < 3, heartATP = 1000; end
if ~isempty(brainATP), model = changeRxnBounds(model, 'Brain_DM_atp_c_', brainATP, 'l'); end
if ~isempty(heartATP), model = changeRxnBounds(model, 'Heart_DM_atp_c_', heartATP, 'l'); end
model = changeRxnBounds(model, 'Whole_body_objective_rxn', 1, 'b');
end
