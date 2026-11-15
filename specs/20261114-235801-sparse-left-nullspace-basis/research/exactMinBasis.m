function [weight, rays, nSupports] = exactMinBasis(S, maxSupports)
% exactMinBasis  Research (plan phase). Minimum-weight non-negative basis of the left nullspace of
% S, by enumerating every elementary support with a MILP and no-good cuts, then the matroid
% greedy rule in increasing support size. Exact, for small S only.
%   MILP: minimise sum(z) s.t. S'*w = 0, sum(w) = 1, 0 <= w <= z, z binary, and for each support
%   found so far, sum(z(support)) <= |support| - 1 (excludes it and every superset).
[m, n] = size(S);
supports = {};
while numel(supports) < maxSupports
    nCut = numel(supports);
    A = [S', sparse(n, m); ones(1, m), sparse(1, m); speye(m), -speye(m)];
    b = [zeros(n, 1); 1; zeros(m, 1)];
    csense = [repmat('E', n + 1, 1); repmat('L', m, 1)];
    for k = 1:nCut
        A = [A; sparse(1, m), sparse(1, supports{k}, 1, 1, m)]; %#ok<AGROW>
        b = [b; numel(supports{k}) - 1]; %#ok<AGROW>
        csense = [csense; 'L']; %#ok<AGROW>
    end
    MILP = struct('A', A, 'b', b, 'c', [zeros(m, 1); ones(m, 1)], 'lb', zeros(2*m, 1), ...
        'ub', ones(2*m, 1), 'csense', csense, 'osense', 1, 'vartype', [repmat('C', m, 1); repmat('B', m, 1)], ...
        'x0', []);
    sol = solveCobraMILP(MILP);
    if sol.stat ~= 1
        break
    end
    supports{end + 1} = find(sol.full(m + 1:end) > 0.5)'; %#ok<AGROW>
end
nSupports = numel(supports);
sizes = cellfun(@numel, supports);
[~, order] = sort(sizes);
rays = sparse(0, m);
for k = order
    sup = supports{k};
    v = null(full(S(sup, :)'));
    if size(v, 2) ~= 1
        continue
    end
    v = abs(v) / sum(abs(v));
    trial = [rays; sparse(1, sup, v, 1, m)];
    cols = any(trial ~= 0, 1);
    if rank(full(trial(:, cols))) == size(trial, 1)
        rays = trial;
    end
end
weight = nnz(rays);
end
