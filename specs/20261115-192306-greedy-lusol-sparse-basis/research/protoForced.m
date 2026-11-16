function F = protoForced(N, Zpos, thresholds, timeLimit)
% protoForced  Research (plan phase). How much of the basis weight is forced?
% For a threshold T, let U be the metabolites covered ONLY by rays of Zpos with support > T. Every basis spans
% the nullspace, so at least r = rank(Z(U,:)) of its rays touch U (Z = LUSOL nullspace basis, m x d). Every ray
% touching U has support >= s = min support of a non-negative left-nullspace vector touching U, found by the
% MILP  min 1'z  s.t.  N'w = 0, 1'w = 1, 0 <= w <= z, z binary, sum(w(U)) >= delta.
% So any basis carries at least r rays of support >= s, i.e. weight >= r*s on those rays.
if nargin < 4, timeLimit = 300; end
m = size(N, 1);
Z = getNullSpace(N', 0);
supp = full(sum(Zpos ~= 0, 2));
F = struct('threshold', {}, 'nRays', {}, 'U', {}, 'rankU', {}, 'minSupport', {}, 'milpStat', {}, 'bound', {});
for T = thresholds
    big = supp > T;
    U = any(Zpos(big, :) ~= 0, 1)' & ~any(Zpos(~big, :) ~= 0, 1)';
    r = rank(full(Z(U, :)));
    n = size(N, 2); delta = 1e-7;
    A = [N', sparse(n, m); ones(1, m), sparse(1, m); speye(m), -speye(m); double(U'), sparse(1, m)];
    b = [zeros(n, 1); 1; zeros(m, 1); delta];
    csense = [repmat('E', n + 1, 1); repmat('L', m, 1); 'G'];
    MILP = struct('A', A, 'b', b, 'c', [zeros(m, 1); ones(m, 1)], 'lb', zeros(2*m, 1), 'ub', ones(2*m, 1), ...
        'csense', csense, 'osense', 1, 'vartype', [repmat('C', m, 1); repmat('B', m, 1)], 'x0', []);
    sol = solveCobraMILP(MILP, 'timeLimit', timeLimit);
    s = NaN;
    if isfield(sol, 'full') && ~isempty(sol.full)
        s = round(sum(sol.full(m + 1:end) > 0.5));
    end
    % with a time limit the MILP gives an incumbent (upper) and a bound; report the objective bound if present
    sBound = NaN;
    if isfield(sol, 'origStat'), stat = sol.origStat; else, stat = sol.stat; end
    if isfield(sol, 'objBound') && ~isempty(sol.objBound), sBound = sol.objBound; end
    F(end+1) = struct('threshold', T, 'nRays', nnz(big), 'U', nnz(U), 'rankU', r, ...
        'minSupport', [s, sBound], 'milpStat', {stat}, 'bound', r * s); %#ok<AGROW>
    fprintf('T=%5d: rays %3d |U| %5d rank %3d  min support touching U: incumbent %g bound %g (stat %s)  => >= %d rays of support >= that\n', ...
        T, nnz(big), nnz(U), r, s, sBound, num2str(stat), r);
end
end
