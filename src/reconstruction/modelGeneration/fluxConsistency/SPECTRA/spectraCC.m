function [ConsReacIDS, orientation, V] = spectraCC(model, tol, consistencyType, seed, detectionCutoff, useCoupling, solverTol, printLevel)
% Identifies flux-consistent (or topologically consistent) reactions in a metabolic model
% using paired forward and reverse linear programs with shared random objective weights.
%
% USAGE:
%
%    [ConsReacIDS, orientation, V] = spectraCC(model, tol, consistencyType, seed, detectionCutoff, useCoupling, solverTol, printLevel)
%
% INPUTS:
%    model:              COBRA model structure containing at least:
%
%                          * .S - `m x n` stoichiometric matrix
%                          * .lb - `n x 1` lower flux bounds
%                          * .ub - `n x 1` upper flux bounds
%                          * .rxns - `n x 1` cell array of reaction identifiers
%
% OPTIONAL INPUTS:
%    tol:                Target minimum absolute flux driven by the forward and
%                        reverse consistency LPs (Default: `1e-4`).
%    consistencyType:    `'stoichiometry'` for steady state (`S*v = b`, respecting
%                        `model.csense` when present; default) or `'topology'`
%                        for metabolic accumulation (`S*v >= 0`).
%    seed:               RNG seed for reproducible random LP objective weights
%                        (Default: `[]`).
%    detectionCutoff:    Minimum absolute flux at which a reaction is marked
%                        consistent (Default: `0.99 * tol`).
%    useCoupling:        Honor additional COBRA linear coupling constraints and
%                        extra variables (`C`, `d`, `dsense`, `E`, `D`) via
%                        `buildOptProblemFromModel` (Default: `true`, matching `fastcc`).
%    solverTol:          LP feasibility and optimality tolerance passed per solve,
%                        or `'default'` to keep active COBRA session tolerances
%                        (Default: `1e-9`).
%    printLevel:         Verbosity level: `0` = silent (default), `1` = summary,
%                        `2` = per-iteration progress.
%
% OUTPUTS:
%    ConsReacIDS:        Column vector of indices of consistent reactions in `model.rxns`.
%    orientation:        `n x 1` vector with `-1` for reactions irreversible in the
%                        reverse direction (`lb < 0` and `ub <= 0`) and `+1` otherwise.
%    V:                  `n x k` matrix of feasible flux vectors witnessing consistency
%                        in the original reaction orientations (computed when `nargout >= 3`).
%
% EXAMPLE:
%
%    model = getDistributedModel('ecoli_core_model.mat');
%    consistentIDs = spectraCC(model, 1e-4);
%
% NOTE:
%
%    In each active round, `spectraCC` draws one weight vector `w ~ U(1, 1.1)` on the
%    remaining unverified reactions and shares it between the forward and reverse LPs
%    to prevent anti-parallel cancellation across coupled reversible pathways.
%    For ill-scaled models whose bounds span many orders of magnitude (such as whole-body
%    models), pass `solverTol = 'default'` to use the active COBRA session tolerances.
%
% .. Author:
%       - Pavan Kumar S, BioSystems Engineering and control (BiSECt) lab, IIT Madras

if ~exist('tol', 'var') || isempty(tol)
    tol = 1e-4;
end
if ~isnumeric(tol) || ~isscalar(tol) || ~isfinite(tol) || tol <= 0
    error('spectraCC:badTol', 'tol must be a positive finite scalar.');
end

if ~exist('consistencyType', 'var') || isempty(consistencyType)
    consistencyType = 'stoichiometry';
end
if (ischar(consistencyType) || (isstring(consistencyType) && isscalar(consistencyType))) && strcmp(consistencyType, 'stoichiometry')
    steadystate = 1;
elseif (ischar(consistencyType) || (isstring(consistencyType) && isscalar(consistencyType))) && strcmp(consistencyType, 'topology')
    steadystate = 0;
else
    error('spectraCC:badConsistencyType', ...
        'consistencyType must be ''stoichiometry'' or ''topology'', not ''%s''.', char(consistencyType));
end

if ~exist('detectionCutoff', 'var') || isempty(detectionCutoff)
    detectionCutoff = 0.99 * tol;
end
if ~isnumeric(detectionCutoff) || ~isscalar(detectionCutoff) || ~isfinite(detectionCutoff) || detectionCutoff <= 0
    error('spectraCC:badDetectionCutoff', 'detectionCutoff must be a positive finite scalar.');
end

if ~exist('useCoupling', 'var') || isempty(useCoupling)
    useCoupling = true;
end
useCoupling = logical(useCoupling);

if ~exist('solverTol', 'var')
    solverTol = [];
end

if ~exist('printLevel', 'var') || isempty(printLevel)
    printLevel = 0;
end

if exist('seed', 'var') && ~isempty(seed)
    rng(seed);
end

[~, n] = size(model.S);
collectModes = (nargout >= 3);
if n == 0
    ConsReacIDS = zeros(0, 1);
    orientation = zeros(0, 1);
    V = zeros(0, 0);
    return
end

lpParams = localLpTolerances(solverTol);
baseLP = localBuildBaseLP(model, steadystate, useCoupling);

% Orient reverse-only irreversible reactions (lb < 0 and ub <= 0) forward in both S and C
orientation = ones(n, 1);
IrR = model.lb < 0 & model.ub <= 0;
if any(IrR)
    irIdx = find(IrR);
    baseLP.A(:, irIdx) = -baseLP.A(:, irIdx);
    tempUb = baseLP.ub(irIdx);
    baseLP.ub(irIdx) = -baseLP.lb(irIdx);
    baseLP.lb(irIdx) = -tempUb;
    orientation(irIdx) = -1;
end

rev = true(n, 1);
rev(baseLP.lb(1:n) >= 0) = false;

if printLevel > 0
    fprintf('%6u\t%s\n', n, 'Total reactions');
    fprintf('%6u\t%s\n', sum(rev), 'Reversible reactions.');
    fprintf('%6u\t%s\n', n - sum(rev), 'Irreversible reactions.');
end

V = zeros(n, 0);
prev_rxns = false(n, 1);
temp_core = true(n, 1);

while any(temp_core) && sum(temp_core) ~= sum(prev_rxns)
    prev_rxns = temp_core;
    iterWeights = zeros(n, 1);
    iterWeights(temp_core) = 1 + 0.1 * rand(sum(temp_core), 1);

    [flux1, stat1] = localSolveConsistencyLP(baseLP, n, find(temp_core), tol, false, lpParams, iterWeights, printLevel);
    if stat1 ~= 1
        break
    end
    newlyConsistent1 = temp_core & (abs(flux1) >= detectionCutoff);
    if any(newlyConsistent1)
        temp_core(newlyConsistent1) = false;
        if collectModes
            V = [V, flux1 .* orientation]; %#ok<AGROW>
        end
    end

    revCoreIdx = find(rev & temp_core);
    if ~isempty(revCoreIdx)
        [flux2, stat2] = localSolveConsistencyLP(baseLP, n, revCoreIdx, tol, true, lpParams, iterWeights, printLevel);
        if stat2 == 1
            newlyConsistent2 = temp_core & (abs(flux2) >= detectionCutoff);
            if any(newlyConsistent2)
                temp_core(newlyConsistent2) = false;
                if collectModes
                    V = [V, flux2 .* orientation]; %#ok<AGROW>
                end
            end
        end
    end

    if printLevel > 1
        fprintf('%6u\t%s\n', n - sum(temp_core), 'Flux consistent reactions.');
    end
end

ConsReacIDS = find(~temp_core);

if printLevel > 0 && numel(ConsReacIDS) == n
    fprintf('%s\n', 'spectraCC.m: The input model is entirely flux consistent.');
end
end

function baseLP = localBuildBaseLP(model, steadystate, useCoupling)
% Assemble the base linear constraint block before auxiliary consistency variables are appended.
[m, n] = size(model.S);

if useCoupling
    if isfield(model, 'C') && ~isempty(model.C)
        if size(model.C, 2) ~= n
            error('spectraCC:badC', ...
                'model.C has %d columns but the model has %d reactions.', size(model.C, 2), n);
        end
        nCtrs = size(model.C, 1);
        if ~isfield(model, 'd') || numel(model.d) ~= nCtrs
            error('spectraCC:badD', ...
                'model.d must hold one right-hand side per coupling constraint (%d expected).', nCtrs);
        end
        if ~isfield(model, 'dsense') || numel(model.dsense) ~= nCtrs
            error('spectraCC:badDsense', ...
                'model.dsense must hold one constraint sense per coupling constraint (%d expected).', nCtrs);
        end
    end

    workModel = model;
    if ~steadystate
        workModel.b = zeros(m, 1);
        workModel.csense = repmat('G', m, 1);
        if isfield(workModel, 'dxdt')
            workModel = rmfield(workModel, 'dxdt');
        end
    elseif ~isfield(workModel, 'csense') || isempty(workModel.csense)
        workModel.csense = repmat('E', m, 1);
    end

    optProblem = buildOptProblemFromModel(workModel);
    baseLP.A = sparse(optProblem.A);
    baseLP.b = full(reshape(optProblem.b, [], 1));
    if isfield(optProblem, 'csense') && ~isempty(optProblem.csense)
        baseLP.csense = reshape(optProblem.csense, [], 1);
    else
        baseLP.csense = reshape(workModel.csense, [], 1);
    end
    baseLP.lb = full(reshape(optProblem.lb, [], 1));
    baseLP.ub = full(reshape(optProblem.ub, [], 1));
else
    baseLP.A = sparse(model.S);
    if steadystate
        if isfield(model, 'b') && ~isempty(model.b)
            baseLP.b = full(reshape(model.b, [], 1));
        else
            baseLP.b = zeros(m, 1);
        end
        if isfield(model, 'csense') && ~isempty(model.csense)
            baseLP.csense = reshape(model.csense, [], 1);
        else
            baseLP.csense = repmat('E', m, 1);
        end
    else
        baseLP.b = zeros(m, 1);
        baseLP.csense = repmat('G', m, 1);
    end
    baseLP.lb = full(reshape(model.lb, [], 1));
    baseLP.ub = full(reshape(model.ub, [], 1));
end
end

function [flux, stat] = localSolveConsistencyLP(baseLP, n, targetIdx, tol, isReverse, lpParams, objWeights, printLevel)
% Solve LPforwardCC (isReverse = false) or LPreverseCC (isReverse = true) over targetIdx.
nTarget = numel(targetIdx);
[nBaseRows, nBaseVars] = size(baseLP.A);

w = reshape(objWeights(targetIdx), nTarget, 1);
Aineq = [sparse((1:nTarget)', targetIdx, 1, nTarget, nBaseVars), -speye(nTarget)];
bineq = zeros(nTarget, 1);

if isReverse
    csenseineq = repmat('L', nTarget, 1);
    zLb = -tol * ones(nTarget, 1);
    zUb = Inf(nTarget, 1);
    zObj = w;
else
    csenseineq = repmat('G', nTarget, 1);
    zLb = -Inf(nTarget, 1);
    zUb = tol * ones(nTarget, 1);
    zObj = -w;
end

LPproblem = struct();
LPproblem.A = [baseLP.A, sparse(nBaseRows, nTarget); Aineq];
LPproblem.b = [baseLP.b; bineq];
LPproblem.lb = [baseLP.lb; zLb];
LPproblem.ub = [baseLP.ub; zUb];
LPproblem.c = [zeros(nBaseVars, 1); zObj];
LPproblem.osense = 1;
LPproblem.csense = [baseLP.csense; csenseineq];

solution = solveCobraLP(LPproblem, lpParams{:});
stat = solution.stat;
if stat ~= 1
    if printLevel > 0
        fprintf('%s%s\n', num2str(solution.stat), ' = solution.stat');
        fprintf('%s%s\n', num2str(solution.origStat), ' = solution.origStat');
    end
    warning('spectraCC:nonOptimalLP', 'LP solution may not be optimal');
end

if stat == 1 && ~isempty(solution.full)
    flux = solution.full(1:n);
else
    flux = nan(n, 1);
end
end

function params = localLpTolerances(solverTol)
% Return per-solve feasibility and optimality tolerances for solveCobraLP without mutating globals.
FLOOR = 1e-9;

if ~exist('solverTol', 'var') || isempty(solverTol)
    params = {'feasTol', FLOOR, 'optTol', FLOOR};
    return
end
if (ischar(solverTol) || (isstring(solverTol) && isscalar(solverTol))) && strcmpi(solverTol, 'default')
    params = {};
    return
end
if ~isnumeric(solverTol) || ~isscalar(solverTol) || ~isfinite(solverTol) || solverTol <= 0
    error('spectraCC:badSolverTol', ...
        'solverTol must be a positive finite scalar or ''default''.');
end
if solverTol < FLOOR
    warning('spectraCC:belowFloor', ...
        'Solver tolerance %.0e is below the minimum supported floor %.0e; raising to %.0e.', ...
        solverTol, FLOOR, FLOOR);
    solverTol = FLOOR;
end

params = {'feasTol', solverTol, 'optTol', solverTol};
end
