function bmr = calculateModelBMR(model, varargin)
% Calculates the basal metabolic rate (BMR) of a whole-body model.
%
% Basal metabolic flux method [1]: under resting conditions (setBMRConditions), the
% basal flux distribution is the flux vector with the smallest Euclidean norm. The ATP
% consumed by all reactions is summed and converted to kcal with 64 kJ per mol ATP [2].
% The quadratic program converges after the coupling constraints are reformulated
% (liftCouplingConstraints [3]) and, with Gurobi, solved by the barrier method without
% crossover. For BMR equations from body size see calculateBMR.
%
% USAGE:
%
%    bmr = calculateModelBMR(model)       % solves the basal flux distribution
%    bmr = calculateModelBMR(model, v)    % BMR of a given flux vector
%
% INPUTS:
%    model:      whole-body model
%
% OPTIONAL INPUTS:
%    v:          flux vector, mmol/day; if given, no optimisation is run
%    brainATP:   minimum brain ATP hydrolysis, mmol/day (default 3500; see setBMRConditions)
%    heartATP:   minimum heart ATP hydrolysis, mmol/day (default 1000)
%    kJperATP:   energy per mol ATP hydrolysed (default 64 [2])
%    timeLimit:  solver time limit, s (default 1800)
%    summary:    true to return the reactions that consume ATP (default false)
%
% OUTPUT:
%    bmr:        structure with fields kcal (BMR, kcal/day), atp (ATP consumed,
%                mmol/day), stat (solver status), v (flux vector) and, if requested,
%                summary (table of the ATP-consuming reactions: reaction, organ, flux,
%                ATP consumed in mmol/day and % of the total, largest first)
%
% REFERENCES:
%    [1] Thiele et al. (2020) Mol Syst Biol. https://doi.org/10.15252/msb.20198982
%    [2] Wackerhage et al. (1998) J Appl Physiol. https://doi.org/10.1152/jappl.1998.85.6.2140
%    [3] Sun et al. (2013) BMC Bioinformatics. https://doi.org/10.1186/1471-2105-14-240
%
% .. Author: - Anna Sheehy, 2026

p = inputParser;
p.addOptional('v', [], @isnumeric);
p.addParameter('brainATP', 3500, @isnumeric);
p.addParameter('heartATP', 1000, @isnumeric);
p.addParameter('kJperATP', 64, @isnumeric);
p.addParameter('timeLimit', 1800, @isnumeric);
p.addParameter('summary', false, @islogical);
p.parse(varargin{:});
opt = p.Results;
bmr = struct('kcal', NaN, 'atp', NaN, 'stat', 1, 'v', opt.v(:));

if isempty(opt.v)
    m = setBMRConditions(model, opt.brainATP, opt.heartATP);
    m.c(:) = 0;
    m.osenseStr = 'min';
    if isfield(m, 'C') && ~isempty(m.C) && ~(isfield(m, 'evars') && ~isempty(m.evars))   % not yet lifted
        m = liftCouplingConstraints(m, 1e4, 0);
    end
    param = struct('secondsTimeLimit', opt.timeLimit);
    if strcmpi(getCobraSolver('QP'), 'gurobi')
        param.Method = 2; param.Crossover = 0; param.NumericFocus = 3; param.BarHomogeneous = 1;
    end
    for minNorm = [1e-6 1e-4 1e-2]   % a larger weight is used only if a solve fails
        param.minNorm = minNorm;
        sol = optimizeWBModel(m, param);
        if ismember(sol.stat, [1 3]) && ~isempty(sol.v), break, end
    end
    bmr.stat = sol.stat;
    if ~ismember(sol.stat, [1 3]) || isempty(sol.v), bmr.v = []; return, end
    bmr.v = sol.v(1:numel(model.rxns));
end

% ATP consumed by each reaction: ATP used in the direction the reaction runs, in all organs
% and compartments
S = model.S(contains(model.mets, '_atp['), :);
v = bmr.v;
perRxn = full(sum(max(-S, 0), 1))' .* max(v, 0) + full(sum(max(S, 0), 1))' .* max(-v, 0);
bmr.atp = sum(perRxn);
bmr.kcal = bmr.atp / 1000 * opt.kJperATP / 4.184;
if opt.summary
    k = find(perRxn > 0);
    [~, o] = sort(perRxn(k), 'descend');
    k = k(o);
    bmr.summary = table(model.rxns(k), regexprep(model.rxns(k), '_.*$', ''), v(k), perRxn(k), 100 * perRxn(k) / bmr.atp, ...
        'VariableNames', {'rxn', 'organ', 'flux', 'ATP', 'percent'});
end
end
