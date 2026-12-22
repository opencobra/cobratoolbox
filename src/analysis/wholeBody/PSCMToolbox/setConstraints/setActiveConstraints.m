function [model, bout] = setActiveConstraints(model, bodyWeight, METs, minutes, varargin)
% Imposes a bout of physical activity on a whole-body model.
%
% The energy of the bout above rest, (METs - 1) x body weight x hours with 1 MET =
% 1 kcal/kg/h [1], is converted to ATP with 64 kJ/mol [2] and set as the minimum flux of
% muscle ATP hydrolysis (Muscle_DM_atp_c_). Its O2 cost, (METs - 1) x 3.5 mL O2/kg/min
% [1], is added to the O2 uptake limits of the whole body (EX_o2[a]) and, by default,
% of muscle (Muscle_EX_o2(e)_[bc]); without the latter the resting muscle O2 limit caps
% muscle work. Amounts are per day, so the bout is added to one day of metabolism.
%
% USAGE:
%
%    [model, bout] = setActiveConstraints(model, 70, 9.3, 60)
%    [model, bout] = setActiveConstraints(model, 70, 9.3, 60, 'stores', true)
%
% INPUTS:
%    model:       whole-body model
%    bodyWeight:  body weight, kg
%    METs:        intensity of the activity, metabolic equivalents [1]
%    minutes:     duration of the activity, min
%
% OPTIONAL INPUTS (name-value):
%    muscleO2:    add the O2 cost to the muscle O2 uptake limit (default true)
%    stores:      allow release of liver and muscle glycogen and adipose
%                 triacylglycerol (default false)
%
% OUTPUTS:
%    model:       model with the bout imposed
%    bout:        structure with the bout's energy (kcal), ATP (mmol) and O2 (mmol)
%
% REFERENCES:
%    [1] Herrmann et al. (2024) J Sport Health Sci. https://doi.org/10.1016/j.jshs.2023.10.010
%    [2] Wackerhage et al. (1998) J Appl Physiol. https://doi.org/10.1152/jappl.1998.85.6.2140
%
% .. Author: - Anna Sheehy, 2026

p = inputParser;
p.addParameter('muscleO2', true, @islogical);
p.addParameter('stores', false, @islogical);
p.parse(varargin{:});

bout.kcal = (METs - 1) * bodyWeight * minutes / 60;
bout.atp = bout.kcal * 4.184 / 64 * 1000;
bout.o2 = (METs - 1) * 3.5 * bodyWeight * minutes / 22.4;   % 22.4 mL per mmol of gas

model = changeRxnBounds(model, 'Muscle_DM_atp_c_', bout.atp, 'l');
iO2 = strcmp(model.rxns, 'EX_o2[a]');
model.lb(iO2) = model.lb(iO2) - bout.o2;
if p.Results.muscleO2
    iM = strcmp(model.rxns, 'Muscle_EX_o2(e)_[bc]');
    model.lb(iM) = model.lb(iM) - bout.o2;
end
if p.Results.stores
    model = changeRxnBounds(model, {'Liver_sink_glygn2(c)'; 'Muscle_sink_glygn2(c)'; 'Adipocytes_sink_tag_hs(c)'}, -1e6, 'l');
end
end
