function result = protoSparse(S, opts)
% protoSparse  Research prototype (plan phase; not toolbox code). Builds a non-negative basis of
% the left nullspace of S (rows: metabolites) from ANCHORED sparse LPs:
%
%     minimise c'*w  subject to  S'*w = 0,  w >= 0,  g'*w = 1,
%
% where g is orthogonal to every ray held, so any feasible w is independent of them.
%   Phase A: g = e_i for a metabolite i no held ray covers (independence for free).
%   Phase B: once every reachable metabolite is covered, g = a random vector projected off
%            the span of the held rays, with one sign retry.
% Every optimal vertex lies on an extreme ray of the cone {w >= 0, S'*w = 0}.
% Candidates are pooled and accepted sparsest first (matroid greedy over the pool).
%
% opts fields: poolSize (anchors solved per refill, default 1), anchorOrder ('random' |
% 'lowDegree'), reweight (extra reweighted-l1 solves per candidate, default 0), seed,
% acceptanceTarget, maxLP.

if ~isfield(opts, 'poolSize'), opts.poolSize = 1; end
if ~isfield(opts, 'anchorOrder'), opts.anchorOrder = 'random'; end
if ~isfield(opts, 'reweight'), opts.reweight = 0; end
if ~isfield(opts, 'seed'), opts.seed = 1; end
if ~isfield(opts, 'maxLP'), opts.maxLP = Inf; end
rng(opts.seed, 'twister');
[m, ~] = size(S);
d = m - getRankLUSOL(S, 0);
held = sparse(0, m);
phase = zeros(0, 1);
covered = false(m, 1);
unreachable = false(m, 1);
pool = struct('w', {}, 'anchor', {}, 'support', {});
nLP = 0; nAccuracyReject = 0; nDependent = 0; nPhaseB = 0;
switch opts.anchorOrder
    case 'lowDegree'
        degree = full(sum(S ~= 0, 2));
        order = sortrows([degree, rand(m, 1), (1:m)'], [1 2]);
        order = order(:, 3);
    otherwise
        order = randperm(m)';
end
t = tic;
while size(held, 1) < d && nLP < opts.maxLP
    % refill the pool from uncovered anchors
    free = order(~covered(order) & ~unreachable(order));
    free = setdiff(free, [pool.anchor], 'stable');
    for k = 1:min(opts.poolSize - numel(pool), numel(free))
        i = free(k);
        [w, nSolved] = anchoredRay(S, sparse(i, 1, 1, m, 1), opts.reweight);
        nLP = nLP + nSolved;
        if isempty(w)
            unreachable(i) = true;
            continue
        end
        pool(end + 1) = struct('w', w, 'anchor', i, 'support', nnz(w)); %#ok<AGROW>
    end
    if isempty(pool)
        % Phase B: every reachable metabolite is covered
        [w, nSolved] = phaseBRay(S, held, opts.reweight);
        nLP = nLP + nSolved; nPhaseB = nPhaseB + 1;
        if isempty(w)
            break
        end
        pool(1) = struct('w', w, 'anchor', 0, 'support', nnz(w));
    end
    [~, best] = min([pool.support]);
    cand = pool(best); pool(best) = [];
    if norm(S' * cand.w, inf) > opts.acceptanceTarget
        nAccuracyReject = nAccuracyReject + 1;
        if cand.anchor > 0, unreachable(cand.anchor) = true; end
        continue
    end
    independent = cand.anchor == 0 || ~covered(cand.anchor);
    if ~independent
        trial = [held; cand.w'];
        cols = any(trial ~= 0, 1);
        independent = getRankLUSOL(trial(:, cols)) == size(trial, 1);
    end
    if ~independent
        nDependent = nDependent + 1;
        continue
    end
    held = [held; cand.w']; %#ok<AGROW>
    phase(end + 1, 1) = 1 + (cand.anchor == 0); %#ok<AGROW>
    covered = covered | (cand.w ~= 0);
end
rowSupport = full(sum(held ~= 0, 2));
result = struct('rays', size(held, 1), 'expected', d, 'nnz', sum(rowSupport), 'maxRow', max(rowSupport), ...
    'nLP', nLP, 'nAccuracyReject', nAccuracyReject, 'nDependent', nDependent, 'nPhaseB', nPhaseB, ...
    'elapsed', toc(t), 'worst', full(max(max(abs(held * S), [], 2))), 'nonNeg', full(all(held(:) >= 0)));
result.Zpos = held;
result.phase = phase;
result.rowSupport = rowSupport;
end

function [w, nSolved] = anchoredRay(S, g, nReweight)
% min c'*w s.t. S'*w = 0, g'*w = 1, w >= 0; c = 1, then reweighted c_j = 1/(w_j + delta).
[m, n] = size(S);
c = ones(m, 1);
w = [];
nSolved = 0;
for pass = 0:nReweight
    LP = struct('A', [S'; g'], 'b', [zeros(n, 1); 1], 'c', c, 'lb', zeros(m, 1), 'ub', inf(m, 1), ...
        'csense', repmat('E', n + 1, 1), 'osense', 1);
    sol = solveCobraLP(LP);
    nSolved = nSolved + 1;
    if sol.stat ~= 1
        return
    end
    x = max(sol.full, 0);
    w = sparse(x);
    if pass < nReweight
        c = 1 ./ (x + 1e-6 * max(x));
    end
end
end

function [w, nSolved] = phaseBRay(S, held, nReweight)
% g = random vector projected off the span of the held rays; try +g, then -g.
m = size(S, 1);
r = randn(m, 1);
if isempty(held)
    g = r;
else
    H = held';
    g = r - H * (H \ r);
end
nSolved = 0;
for s = [1 -1]
    [w, k] = anchoredRay(S, s * sparse(g), nReweight);
    nSolved = nSolved + k;
    if ~isempty(w)
        return
    end
end
end
