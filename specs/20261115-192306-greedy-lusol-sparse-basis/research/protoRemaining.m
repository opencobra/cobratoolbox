function R = protoRemaining(N, option, seed, poolPhaseB, exchangePool)
% protoRemaining  Research (plan phase, no source edits). Completes a non-negative left nullspace basis of N
% from the sign-definite LUSOL columns (the seed), with one of several options for the remaining directions.
%
% Key fact used (research R3): Z = getNullSpace(N') is, up to a row permutation and positive column scaling,
% [X; I]. So every column j has a PRIVATE row r_j, nonzero in column j only, and for any w in the left
% nullspace, w = Z*lambda with lambda_j = w(r_j)/Z(r_j,j). The coordinates of w along the mixed-sign
% (uncovered) columns M are therefore read off |M| rows of w, and a ray is independent of the seed and of the
% rays held iff those coordinates raise the rank of a |M| x |M| matrix.
%
% option:
%   'b'  anchored LP in metabolite space, min 1'w s.t. N'w = 0, w >= 0, w(r_j) = 1, one per mixed column j;
%        candidates pooled and accepted sparsest first; phase B (random direction in the uncovered
%        coordinates, orthogonal to those held) fills what remains.
%   'c'  as 'b' but the LP is posed in nullspace coordinates lambda (d variables): min 1'Z*lambda s.t.
%        Z*lambda >= 0, lambda_j = 1.
%   'd'  repair: w restricted to span(seed columns, z_j), lambda_j = 1, so lambda_M = e_j and all candidates
%        are independent; falls back to 'b' for a j where it is infeasible.
%   'g'  rounds: K = poolPhaseB anchors on metabolites no held ray covers, lambda-space LPs, accept the
%        sparsest candidate that raises the rank, repeat; then 'c'-style completion if needed.
%   'f'  as 'b' with three rounds of reweighted L1 (weights 1./(w + delta)) per LP.
if nargin < 4, poolPhaseB = 5; end
if nargin < 5, exchangePool = 0; end
rng(seed);
t0 = tic;
[m, ~] = size(N);
[Z, ~] = getNullSpace(N', 0);
d = size(Z, 2);
colmax = full(max(abs(Z), [], 1));
rtol = 1e-9;
sdp = full(all(Z >= -rtol*colmax, 1));
sdn = full(all(Z <= rtol*colmax, 1)) & ~sdp;
Zc = Z; Zc(abs(Z) < rtol*colmax) = 0;
seedCols = find(sdp | sdn);
M = find(~(sdp | sdn));
seedRays = [max(Zc(:, sdp), 0), max(-Zc(:, sdn), 0)];      % m x nSeed
% private rows
nzPerRow = full(sum(Zc ~= 0, 2));
priv = zeros(1, d); zpriv = zeros(1, d);
for j = 1:d
    rows = find(nzPerRow == 1 & Zc(:, j) ~= 0);
    [~, k] = max(abs(Zc(rows, j)));
    priv(j) = rows(k); zpriv(j) = Zc(rows(k), j);
end
rM = priv(M); zM = zpriv(M); nM = numel(M);
lamM = @(w) full(w(rM)' ./ zM);
nLP = 0;
held = zeros(0, nM); rays = sparse(m, 0); allCand = sparse(m, 0); unreach = false(m, 1);
if nM > 0 && any(strcmp(option, {'g', 'h'}))
    % rounds: anchor K uncovered metabolites (no seed or held ray touches them, so every candidate is
    % independent of those), accept the sparsest candidate that raises the rank, repeat
    K = poolPhaseB;
    while size(held, 1) < nM
        covered = any(seedRays ~= 0, 2) | any(rays ~= 0, 2) | unreach;
        U = find(~covered);
        if isempty(U), break, end
        pick = U(randperm(numel(U), min(K, numel(U))));
        cand = sparse(m, 0);
        for i = pick(:)'
            [w, ok] = solveAnchored(option, N, Z, seedCols, [], sparse(i, 1, 1, m, 1), 1);
            nLP = nLP + ok.nLP;
            if ok.feasible, cand(:, end+1) = w; else, unreach(i) = true; end %#ok<AGROW>
        end
        if isempty(cand), continue, end
        allCand = [allCand, cand]; %#ok<AGROW>
        [~, order] = sort(full(sum(cand ~= 0, 1)));
        for k = order
            trial = [held; lamM(cand(:, k))];
            if rank(trial, 1e-8*max(1, norm(trial, inf))) > size(held, 1)
                held = trial; rays(:, end+1) = cand(:, k); %#ok<AGROW>
                break
            end
        end
    end
end
if nM > 0 && size(held, 1) < nM
    % pool of anchored candidates, one per uncovered column
    cand = sparse(m, 0);
    for jj = 1:nM
        [w, ok] = solveAnchored(option, N, Z, seedCols, M(jj), sparse(rM(jj), 1, 1, m, 1), 1);
        nLP = nLP + ok.nLP;
        if ok.feasible, cand(:, end+1) = w; end %#ok<AGROW>
    end
    [~, order] = sort(full(sum(cand ~= 0, 1)));
    for k = order
        trial = [held; lamM(cand(:, k))];
        if rank(trial, 1e-8*max(1, norm(trial, inf))) > size(held, 1)
            held = trial; rays(:, end+1) = cand(:, k); %#ok<AGROW>
        end
        if size(held, 1) == nM, break, end
    end
    % phase B: random directions in the uncovered coordinates, orthogonal to those held
    while size(held, 1) < nM
        Q = null(held);
        best = []; bestNnz = inf;
        for p = 1:poolPhaseB
            g = Q * randn(size(Q, 2), 1);
            a = sparse(rM, 1, g' ./ zM, m, 1);
            for sgn = [1, -1]
                [w, ok] = solveAnchored(option, N, Z, seedCols, [], sgn*a, 1);
                nLP = nLP + ok.nLP;
                if ok.feasible, break, end
            end
            if ok.feasible && nnz(w) < bestNnz, best = w; bestNnz = nnz(w); end
        end
        if isempty(best), break, end
        held = [held; lamM(best)]; rays(:, end+1) = best; %#ok<AGROW>
    end
end
if nM > 0 && any(strcmp(option, {'g', 'h'}))
    allCand = [allCand, rays];
    if size(held, 1) == nM && exchangePool > 0
        % exchange pool: anchors on metabolites INSIDE the supports of the remaining rays (covered, so a
        % candidate may be dependent; the pool greedy below sorts that out)
        S = find(any(rays ~= 0, 2) & ~unreach);
        pick = S(randperm(numel(S), min(exchangePool, numel(S))));
        for i = pick(:)'
            [w, ok] = solveAnchored(option, N, Z, seedCols, [], sparse(i, 1, 1, m, 1), 1);
            nLP = nLP + ok.nLP;
            if ok.feasible, allCand(:, end+1) = w; end %#ok<AGROW>
        end
    end
    if size(held, 1) == nM
        % matroid greedy over EVERY candidate generated: the minimum-weight basis within the pool
        [~, order] = sort(full(sum(allCand ~= 0, 1)));
        held2 = zeros(0, nM); rays2 = sparse(m, 0);
        for k = order
            trial = [held2; lamM(allCand(:, k))];
            if rank(trial, 1e-8*max(1, norm(trial, inf))) > size(held2, 1)
                held2 = trial; rays2(:, end+1) = allCand(:, k); %#ok<AGROW>
            end
            if size(held2, 1) == nM, break, end
        end
        if size(held2, 1) == nM && nnz(rays2) <= nnz(rays), held = held2; rays = rays2; end
    end
end
Zpos = [seedRays, rays]';
R.option = option; R.seed = seed; R.d = d; R.nSeed = numel(seedCols); R.nM = nM;
R.rays = size(Zpos, 1); R.complete = (R.rays == d) && getRankLUSOL(Zpos') == d;
R.nnz = nnz(Zpos); R.nnzSeed = nnz(seedRays); R.nnzRemaining = nnz(rays);
R.maxSupport = full(max(sum(Zpos ~= 0, 2)));
R.residual = full(norm(Zpos*N, inf)); R.minEntry = full(min(Zpos(:)));
R.nLP = nLP; R.time = toc(t0);
R.Zpos = Zpos;
end

function [w, info] = solveAnchored(option, N, Z, seedCols, j, a, rounds)
% One anchored candidate. In metabolite space: min c'w, N'w = 0, w >= 0, a'w = 1.
m = size(N, 1);
info.nLP = 0; info.feasible = false; w = [];
if strcmp(option, 'f'), rounds = 3; end
if strcmp(option, 'd') && ~isempty(j)
    cols = [seedCols(:); j];
    Zs = Z(:, cols);
    % lambda-space LP over span(seed, z_j): min 1'Zs*lam s.t. Zs*lam >= 0, lam_end = 1
    LP = struct('A', [Zs; sparse(1, numel(cols), 1, 1, numel(cols))], 'b', [zeros(m, 1); 1], ...
        'c', full(sum(Zs, 1))', 'lb', -inf(numel(cols), 1), 'ub', inf(numel(cols), 1), ...
        'csense', [repmat('G', m, 1); 'E'], 'osense', 1);
    sol = solveCobraLP(LP); info.nLP = 1;
    if sol.stat == 1
        w = max(Zs * sol.full, 0); w(w < 1e-12*max(w)) = 0; w = sparse(w);
        info.feasible = true; return
    end
    option = 'b';   % fall back
end
if any(strcmp(option, {'c', 'g', 'h'}))
    d = size(Z, 2);
    if ~isempty(j), arow = sparse(1, j, 1, 1, d); else, arow = sparse(a' * Z); end
    cw = ones(m, 1);
    nRounds = 1; if strcmp(option, 'h'), nRounds = 3; end
    for r = 1:nRounds
        LP = struct('A', [Z; arow], 'b', [zeros(m, 1); 1], 'c', full(Z' * cw), ...
            'lb', -inf(d, 1), 'ub', inf(d, 1), 'csense', [repmat('G', m, 1); 'E'], 'osense', 1);
        sol = solveCobraLP(LP); info.nLP = info.nLP + 1;
        if sol.stat ~= 1, break, end
        w = max(Z * sol.full, 0); w(w < 1e-12*max(w)) = 0; w = sparse(w);
        info.feasible = true;
        cw = 1 ./ (full(w) + 1e-3 * max(w));
    end
    return
end
n = size(N, 2);
c = ones(m, 1);
for r = 1:rounds
    LP = struct('A', [N'; a'], 'b', [zeros(n, 1); 1], 'c', c, 'lb', zeros(m, 1), 'ub', inf(m, 1), ...
        'csense', [repmat('E', n, 1); 'E'], 'osense', 1);
    sol = solveCobraLP(LP); info.nLP = info.nLP + 1;
    if sol.stat ~= 1
        if r == 1, return, else, break, end
    end
    w = max(sol.full, 0); w(w < 1e-12*max(w)) = 0; w = sparse(w);
    info.feasible = true;
    delta = 1e-3 * max(w);
    c = 1 ./ (full(w) + delta);
end
end
