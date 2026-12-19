% whyElevenRays  Post-closure check (2026-12-19) of the E. coli core dense-tail benchmark:
% why spanning the six element directions with extreme rays uses all 11 rays.
% Reads results/ecoli.ext written by denseTailBenchmark.m. Solves two MILPs over the 54 rays,
% each with big-M 701 and 1e5: minimise the number of rays, and minimise their total support.
% Then prints each element vector's coordinates in the support-optimal rays.
% Run from the repository root: matlab -batch "cd('<this folder>'); whyElevenRays"
fd = fileparts(mfilename('fullpath'));
cd(fd);
net = loadInternalNetwork('ecoli', 0); ev = elementVectors(net, 0);
E = ev.E(:, ev.isConserved); m = size(net.N, 1);
% rays from the lrs output
L = readlines(fullfile(fd, 'results', 'ecoli.ext')); R = [];
inside = false;
for i = 1:numel(L)
    s = strtrim(L(i));
    if s == "begin", inside = true; continue; end
    if s == "end", break; end
    t = split(s); if ~inside || numel(t) ~= m + 1, continue; end
    v = zeros(m + 1, 1);
    for k = 1:m + 1, p = split(t(k), "/"); v(k) = str2double(p(1)); if numel(p) == 2, v(k) = v(k) / str2double(p(2)); end, end
    if v(1) == 0, R(:, end + 1) = v(2:end); end %#ok<AGROW>
end
R = R ./ max(abs(R), [], 1); K = size(R, 2); supp = sum(R ~= 0, 1)';
fprintf('WHY rays %d, rank of all rays %d, rank of E %d\n', K, rank(R), rank(E));
% 1) minimum NUMBER of rays spanning E, and min support, each for M = 701 and M = 1e5
for objective = ["count", "support"]
    for M = [701 1e5]
        k = size(E, 2);
        A = [sparse(m * k, K), kron(speye(k), sparse(R)); ...
             -M * repmat(speye(K), k, 1), speye(K * k); -M * repmat(speye(K), k, 1), -speye(K * k)];
        if objective == "count", c = ones(K, 1); else, c = supp; end
        P = struct('A', A, 'b', [E(:); zeros(2 * K * k, 1)], 'csense', [repmat('E', m * k, 1); repmat('L', 2 * K * k, 1)], ...
            'c', [c; zeros(K * k, 1)], 'lb', [zeros(K, 1); -inf(K * k, 1)], 'ub', [ones(K, 1); inf(K * k, 1)], ...
            'vartype', [repmat('B', K, 1); repmat('C', K * k, 1)], 'osense', 1, 'x0', []);
        sol = solveCobraMILP(P, 'feasTol', 1e-9, 'intTol', 1e-9, 'relMipGapTol', 0, 'timeLimit', 600, 'printLevel', 0);
        ch = find(sol.full(1:K) > 0.5);
        lam = R(:, ch) \ E; res = max(max(abs(R(:, ch) * lam - E))) / max(E(:));
        fprintf('WHY minimise %s M %g: stat %d rays %d support %d rank(chosen) %d refit %.1e maxCoef %.1f\n', ...
            objective, M, sol.stat, numel(ch), sum(supp(ch)), rank(R(:, ch)), res, max(abs(lam(:))));
        if objective == "support" && M == 701, chosen = ch; end
    end
end
% 2) coordinates of each element vector in the 11 chosen rays
lam = R(:, chosen) \ E;
fprintf('WHY nonzero coordinates per element (of %d rays): %s\n', numel(chosen), mat2str(sum(abs(lam) > 1e-9, 1)));
fprintf('WHY rays used by no element: %d\n', nnz(all(abs(lam) <= 1e-9, 2)));
for j = 1:numel(chosen)
    r = R(:, chosen(j)); [~, top] = max(r);
    fprintf('WHY ray %2d support %2d e.g. %-10s coords C..S %s\n', j, supp(chosen(j)), net.mets{top}, mat2str(lam(j, :), 2));
end
