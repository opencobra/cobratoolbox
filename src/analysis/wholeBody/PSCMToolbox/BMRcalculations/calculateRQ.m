function rq = calculateRQ(model, v)
% Calculates the respiratory quotient (RQ) of a whole-body model and of each organ.
%
% Whole body: CO2 breathed out (EX_co2[a]) divided by O2 taken up (-EX_o2[a]), as
% measured by indirect calorimetry, and the same with every exit of CO2 and bicarbonate
% (air, urine, faeces). Organ: net CO2 and bicarbonate released divided by net O2 taken
% up. CO2, bicarbonate and carbonic acid are counted together, as the models
% interconvert them. Measured whole-body RQ is 0.80-0.90 after an overnight fast [1];
% brain RQ is about 1 [2].
%
% USAGE:
%
%    rq = calculateRQ(model, v)
%
% INPUTS:
%    model:   whole-body model
%    v:       flux vector, mmol/day (e.g. bmr.v from calculateModelBMR)
%
% OUTPUT:
%    rq:      structure with fields
%             air:      CO2 breathed out / O2 taken up
%             allExits: all CO2 and bicarbonate leaving the body / O2 taken up
%             O2:       O2 taken up, mmol/day
%             exits:    table of the reactions through which CO2 and bicarbonate leave
%             organs:   table of O2 uptake, CO2 release (mmol/day) and RQ per organ
%
% REFERENCES:
%    [1] Miles-Chan et al. (2015) Int J Obes. https://doi.org/10.1038/ijo.2015.29
%    [2] Kety and Schmidt (1948) J Clin Invest. https://doi.org/10.1172/JCI101994
%
% .. Author: - Anna Sheehy, 2026

v = v(1:numel(model.rxns));
v = v(:);
S = model.S;
ci = ~cellfun(@isempty, regexp(model.mets, '(^|_)(co2|hco3|h2co3)\[\w+\]$', 'once'));
o2 = ~cellfun(@isempty, regexp(model.mets, '(^|_)o2\[\w+\]$', 'once'));
oneSided = (sum(S > 0, 1) == 0 | sum(S < 0, 1) == 0)';

% whole body: exchange, demand and sink reactions
ciOut = -full(sum(S(ci, :), 1))' .* v;
ciOut(~oneSided) = 0;
rq.O2 = full(sum(S(o2, oneSided), 1)) * v(oneSided);
rq.air = v(strcmp(model.rxns, 'EX_co2[a]')) / rq.O2;
rq.allExits = sum(ciOut) / rq.O2;
ex = find(abs(ciOut) > 1e-6);
rq.exits = table(model.rxns(ex), ciOut(ex), 'VariableNames', {'rxn', 'CO2out'});

% organs: CO2 and O2 metabolites with an organ prefix, outside shared compartments (blood, CSF, ...)
gas = find(ci | o2);
tok = regexp(model.mets(gas), '^(\w+?)_(co2|hco3|h2co3|o2)\[(\w+)\]$', 'tokens', 'once');
comp = regexprep(model.mets(gas), '^.*\[(\w+)\]$', '$1');
hasOrgan = ~cellfun(@isempty, tok);
organOf = repmat({''}, numel(model.mets), 1);
inOrgan = hasOrgan & ~ismember(comp, comp(~hasOrgan));
organOf(gas(inOrgan)) = cellfun(@(t) t{1}, tok(inOrgan), 'UniformOutput', false);
organs = unique(organOf(gas(inOrgan)));
[O2uptake, CO2release] = deal(zeros(numel(organs), 1));
for k = 1:numel(organs)
    in = strcmp(organOf, organs{k});
    CO2release(k) = netRelease(S, ci & in, ci & ~in, v, oneSided);
    O2uptake(k) = -netRelease(S, o2 & in, o2 & ~in, v, oneSided);
end
RQ = CO2release ./ O2uptake;
RQ(abs(O2uptake) < 1) = NaN;
rq.organs = sortrows(table(organs, O2uptake, CO2release, RQ), 'O2uptake', 'descend');
end

function out = netRelease(S, inside, outside, v, oneSided)
% net amount of the metabolites 'inside' leaving through the reactions that also involve
% the same kind of metabolite outside, or that are exchange, demand or sink reactions
Si = S(inside, :);
boundary = full(any(Si, 1))' & (full(any(S(outside, :), 1))' | oneSided);
out = -full(sum(Si(:, boundary), 1)) * v(boundary);
end
