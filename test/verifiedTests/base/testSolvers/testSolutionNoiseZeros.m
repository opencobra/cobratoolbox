% The COBRAToolbox: testSolutionNoiseZeros.m
%
% Purpose:
%     - Test that solver noise in optimal primal solutions is returned as
%       exact zeros (the one noise rule), directly through zeroSolutionNoise
%       and end to end through solveCobraLP, solveCobraQP and solveCobraMILP
%
% Function under test:
%     src/base/solvers/zeroSolutionNoise.m
%     src/base/solvers/solveCobraLP.m, solveCobraQP.m, solveCobraMILP.m (post-solve block)
%
% Tier (Constitution III-Coverage):
%     Tier 3 - optimisation; hand-built problems with 3 to 6 variables. The
%     direct sections perturb a known exact optimum within the tolerances,
%     so they do not depend on a solver leaving noise. Zeros and kept
%     entries are asserted exactly; residuals with tolerances. No stored
%     solution vectors.
%
% Coverage exemptions:
%     none
%
% Known defects documented (NOT tested, NOT fixed here):
%     None found.
%
% Authors:
%     - Ronan Fleming, 2026 (certified-zero feature)

currentDir = pwd;
fileDir = fileparts(which('testSolutionNoiseZeros'));
cd(fileDir);

solvers = prepareTest('needsLP', true, 'useSolversIfAvailable', {'gurobi', 'mosek', 'glpk'});

feasTol = 1e-6;
optTol = 1e-6;

%% hand-built LP: max x1, optimum x* = [10 10 10 0 0 0]
% row 1 (E): x1 - x2 - 100*x5 = 0
% row 2 (E): x2 - x3 = 0
% row 3 (L): x3 + x4 + x6 <= 10
LP.A = sparse([1 -1 0 0 -100 0; 0 1 -1 0 0 0; 0 0 1 1 0 1]);
LP.b = [0; 0; 10];
LP.csense = ['E'; 'E'; 'L'];
LP.lb = zeros(6, 1);
LP.ub = 10 * ones(6, 1);
LP.c = [1; 0; 0; 0; 0; 0];
LP.osense = -1;
xStar = [10; 10; 10; 0; 0; 0];

%% (a) direct: noise entries on the optimal face become exactly zero
delta = [0; 0; 0; 3e-7; 5e-9; 4e-7];   % |delta_j| * max_i |A_ij| <= feasTol
[x, report] = zeroSolutionNoise(LP, xStar + delta, feasTol, optTol);
assert(isequal(x(4:6), zeros(3, 1)));
assert(isequal(x(1:3), xStar(1:3)));
assert(report.applied && report.nZeroed == 3 && report.nRestored == 0);
r = LP.A * x - LP.b;
assert(all(abs(r(1:2)) <= feasTol) && r(3) <= feasTol);
assert(abs(report.objectiveChange) <= optTol * max(1, abs(LP.c' * xStar)));

%% (b) direct: small entries that are jointly needed are kept
% row (E): y1 + y2 + y3 = 1.8e-6, each y_j = 0.6e-6
P.A = sparse([1 1 1]);
P.b = 1.8e-6;
P.csense = 'E';
P.lb = zeros(3, 1);
P.ub = ones(3, 1);
P.c = zeros(3, 1);
y0 = 0.6e-6 * ones(3, 1);
[y, report] = zeroSolutionNoise(P, y0, feasTol, optTol);
assert(nnz(y) >= 1);
assert(abs(P.A * y - P.b) <= feasTol);
assert(all(y == 0 | y == y0));
assert(report.nZeroed + nnz(y) == 3);

%% (c) direct: bounds that exclude zero are never overridden
Pc = P;
Pc.lb = [2e-7; 0; 0];
[y, ~] = zeroSolutionNoise(Pc, [2e-7; 0.2e-6; 0], feasTol, optTol);
assert(y(1) == 2e-7);

%% (d) direct: integer variables are never zeroed
Pd = P;
Pd.vartype = ['I'; 'C'; 'C'];
Pd.b = 1e-7;
[y, ~] = zeroSolutionNoise(Pd, [1e-7; 0; 0], feasTol, optTol);
assert(y(1) == 1e-7);

%% (e) direct: inequality rows may move into the interior, not further out
% row (G): z1 + z2 >= 1, z1 = 1, z2 = 5e-7: zeroing z2 violates the row by 5e-7 <= feasTol, allowed
Pe.A = sparse([1 1]);
Pe.b = 1;
Pe.csense = 'G';
Pe.lb = zeros(2, 1);
Pe.ub = 10 * ones(2, 1);
Pe.c = zeros(2, 1);
[z, ~] = zeroSolutionNoise(Pe, [1; 5e-7], feasTol, optTol);
assert(isequal(z, [1; 0]));
% the same row already violated by 9e-7: zeroing z2 would raise the violation to 1.4e-6 > max(feasTol, 9e-7)
[z, report] = zeroSolutionNoise(Pe, [1 - 1.4e-6; 5e-7], feasTol, optTol);
assert(z(2) == 5e-7 && report.nZeroed == 0 && report.nRestored == 1);
% an 'L' row: zeroing moves it into the interior
Pl = Pe;
Pl.csense = 'L';
[z, ~] = zeroSolutionNoise(Pl, [1; 5e-7], feasTol, optTol);
assert(isequal(z, [1; 0]));

%% (f) direct: errors
assert(verifyCobraFunctionError('zeroSolutionNoise', 'inputs', {LP, ones(5, 1), feasTol, optTol}, ...
    'testMessage', 'zeroSolutionNoise: x, lb, ub and c must have 6 entries, and b and csense 3 entries.'));
assert(verifyCobraFunctionError('zeroSolutionNoise', 'inputs', {LP, [NaN; xStar(2:6)], feasTol, optTol}, ...
    'testMessage', 'zeroSolutionNoise: x must be finite.'));

%% (g) end to end, every available LP solver; (h) switch off; (i) non-optimal
infeasibleLP = LP;   % x1 >= 20 conflicts with x1 <= 10
infeasibleLP.A = [LP.A; sparse([1 0 0 0 0 0])];
infeasibleLP.b = [LP.b; 20];
infeasibleLP.csense = [LP.csense; 'G'];
for k = 1:numel(solvers.LP)
    solverOK = changeCobraSolver(solvers.LP{k}, 'LP', 0);
    if ~solverOK
        continue
    end
    fprintf(' -- testSolutionNoiseZeros: LP with %s\n', solvers.LP{k});
    sol = solveCobraLP(LP);
    assert(sol.stat == 1);
    assert(isfield(sol, 'zeroNoise') && sol.zeroNoise.applied);
    x = sol.full;
    r = LP.A * x - LP.b;
    assert(all(abs(r(1:2)) <= feasTol) && r(3) <= feasTol);
    assert(all(x >= LP.lb - feasTol & x <= LP.ub + feasTol));
    assert(abs(sol.obj - LP.c' * x) <= optTol * max(1, abs(sol.obj)));
    % (h) switch off
    sol0 = solveCobraLP(LP, 'zeroNoise', 0);
    assert(isfield(sol0, 'zeroNoise') && ~sol0.zeroNoise.applied);
    % (i) non-optimal: unchanged, not applied
    solInf = solveCobraLP(infeasibleLP);
    assert(solInf.stat ~= 1 && ~solInf.zeroNoise.applied);
end

%% (g) end to end, QP and MILP, if solvers are available
QP = LP;
QP.F = spdiags([0; 0; 0; 1; 1; 1], 0, 6, 6);   % penalise the free entries
for k = 1:numel(solvers.QP)
    if ~changeCobraSolver(solvers.QP{k}, 'QP', 0)
        continue
    end
    fprintf(' -- testSolutionNoiseZeros: QP with %s\n', solvers.QP{k});
    sol = solveCobraQP(QP);
    assert(sol.stat == 1 && sol.zeroNoise.applied);
    x = sol.full;
    r = QP.A * x - QP.b;
    assert(all(abs(r(1:2)) <= feasTol) && r(3) <= feasTol);
    % solveCobraQP reports c'*x + 0.5*x'*F*x of the returned vector
    assert(abs(sol.obj - (QP.c' * x + 0.5 * x' * QP.F * x)) <= optTol * max(1, abs(sol.obj)));
end
MILP = LP;
MILP.vartype = ['C'; 'C'; 'C'; 'C'; 'C'; 'I'];
MILP.x0 = [];
for k = 1:numel(solvers.MILP)
    if ~changeCobraSolver(solvers.MILP{k}, 'MILP', 0)
        continue
    end
    fprintf(' -- testSolutionNoiseZeros: MILP with %s\n', solvers.MILP{k});
    sol = solveCobraMILP(MILP);
    assert(sol.stat == 1 && sol.zeroNoise.applied);
    x = sol.full;
    r = MILP.A * x - MILP.b;
    assert(all(abs(r(1:2)) <= feasTol) && r(3) <= feasTol);
    assert(abs(sol.obj - MILP.c' * x) <= optTol * max(1, abs(sol.obj)));
end

cd(currentDir)
