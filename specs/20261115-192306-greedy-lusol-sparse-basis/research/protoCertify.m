function C = protoCertify(N, Zpos, minSupportToCheck, timeLimit)
% protoCertify  Research (plan phase). Exchange certificate for a non-negative left nullspace basis Zpos (d x m).
% Matroid fact: a basis B is of minimum weight iff, for every f in B, every element e with B - f + e a basis
% has w(e) >= w(f). For ray k of Zpos, the vectors e that can replace it are exactly the non-negative nullspace
% vectors with a non-zero coordinate alpha_k along it, alpha = (B*B')\(B*w), i.e. g_k'*w ~= 0 with
% g_k = B'*((B*B')\e_k). So one MILP per sign:
%   min 1'z  s.t.  N'w = 0, 1'w = 1, 0 <= w <= z, z binary, s*g_k'*w >= delta,  s = +1, -1.
% delta = 1e-3 of the coordinate per unit mass keeps the constraint above solver tolerances, so the certificate is
% exact up to replacements whose coordinate along ray k is below that (reported as a limitation).
% If the optimum is >= nnz(ray k) for every k, no single exchange improves the basis: it is GLOBALLY minimum.
% Rays with support below minSupportToCheck are skipped (reported), which keeps the check affordable; the
% certificate is then conditional on those small rays.
if nargin < 3, minSupportToCheck = 0; end
if nargin < 4, timeLimit = 300; end
[m, n] = size(N);
B = Zpos; d = size(B, 1);
supp = full(sum(B ~= 0, 2));
G = B' * ((B * B') \ speye(d));       % m x d, column k is g_k
[~, order] = sort(supp, 'descend');
C = struct('ray', {}, 'support', {}, 'bestExchange', {}, 'stat', {}, 'time', {});
for k = order(:)'
    if supp(k) < minSupportToCheck, continue, end
    g = full(G(:, k)); g = g * full(sum(B(k, :)));   % g'*(ray_k/1'ray_k) = 1: unit mass of ray k has coordinate 1
    best = inf; stats = {}; t = tic;
    for s = [1, -1]
        delta = 1e-3;   % a replacement must carry >= 1e-3 of ray k's coordinate per unit mass (above solver tolerances)
        A = [N', sparse(n, m); ones(1, m), sparse(1, m); speye(m), -speye(m); s*g', sparse(1, m)];
        b = [zeros(n, 1); 1; zeros(m, 1); delta];
        csense = [repmat('E', n + 1, 1); repmat('L', m, 1); 'G'];
        MILP = struct('A', A, 'b', b, 'c', [zeros(m, 1); ones(m, 1)], 'lb', zeros(2*m, 1), ...
            'ub', ones(2*m, 1), 'csense', csense, 'osense', 1, ...
            'vartype', [repmat('C', m, 1); repmat('B', m, 1)], 'x0', []);
        sol = solveCobraMILP(MILP, 'timeLimit', timeLimit, 'feasTol', 1e-9, 'intTol', 1e-9);   % default tolerances fake sparsity (research R4)
        stats{end+1} = sprintf('%d', sol.stat); %#ok<AGROW>
        if sol.stat == 1 || (isfield(sol, 'full') && ~isempty(sol.full) && sol.stat ~= 0)
            w = sol.full(1:m); w(w < 1e-12 * max(w)) = 0;
            % MILP solutions are feasible only to the solver tolerance: accept a relative residual of 1e-7
            if s * (g' * w) >= 0.5 * delta && norm(N' * w, inf) <= 1e-7 * max(1, norm(N, inf) * max(w))
                best = min(best, nnz(w));
            else
                fprintf('    sign %+d: rejected candidate, coordinate %.2e residual %.2e objective %g\n', s, s * (g' * w), norm(N' * w, inf), sol.obj);
            end
        end
    end
    C(end+1) = struct('ray', k, 'support', supp(k), 'bestExchange', best, 'stat', strjoin(stats, '/'), ...
        'time', toc(t)); %#ok<AGROW>
    fprintf('ray %3d support %5d  sparsest replacement %5g  (stat %s, %.1fs)%s\n', k, supp(k), best, ...
        strjoin(stats, '/'), toc(t), repmat('  <-- IMPROVABLE', 1, best < supp(k)));
end
end
