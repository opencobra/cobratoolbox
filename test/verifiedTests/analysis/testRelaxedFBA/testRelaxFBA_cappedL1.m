% The COBRAToolbox: testRelaxFBA_cappedL1.m
%
% Purpose:
%     - relaxFBA_cappedL1(model, param) finds a minimal set of relaxations of the steady-state
%       constraints (r) and of the flux bounds (p, q) that makes an FBA problem feasible,
%       approximating the zero-norm by a capped-L1 norm solved by DCA (a sequence of LPs). This
%       test checks, on hand-built models with an LP solver: the relaxations satisfy
%       S*v + r = b and lb - p <= v <= ub + q; excluded metabolites and bounds are not relaxed; a
%       given minLB bounds the relaxed lower bounds, and its default is min(-max(ub), min(lb));
%       an omitted toBeUnblockedReactions means no reaction to unblock; toBeUnblockedReactions
%       1 and -1 force a flux in each direction; the C*v <= d constraints; a missing or
%       invalid csense; the infeasible and unbounded subproblems; the input checks of the
%       subproblem; and a subproblem of status 3 (solution not proven optimal). The option
%       excludedReactions is not asserted (defect below).
%
% Function under test:
%     src/analysis/relaxedFBA/relaxFBA_cappedL1.m
%
% Tier (Constitution III-Coverage):
%     Tier 3 - hand-built models of 1 to 3 reactions; every subproblem is an LP (LP solver).
%     Status 3 (solution not proven optimal) is never returned by gurobi for an LP, so that
%     section puts a stub solveCobraLP, written to a temporary folder, first on the path.
%
% Coverage exemptions:
%     164-166 - dead code: inside `if 0` (an override of gamma1, lambda1 and alpha1 that the
%       authors disabled)
%     201-204 - dead code: inside `if 0` (a zero starting point; the random start is used)
%     237, 238, 240, 241, 243, 244, 246, 247 - dead code: the `else` branch of `if 1` (an older
%       subgradient formula)
%     314 - reached only by a subproblem of status 3 at the first iteration with printLevel > 0,
%       which stops with an error at line 316 (defect below)
%     481, 483-486 - dead code: inside `if 0`, the only code that reads excludedReactions
%       (defect below)
%     528-529 - dead code: inside `if 0` (a debug display)
%
% Known defects documented (NOT tested, NOT fixed here):
%     - DEFECT: The documented option excludedReactions has no effect
%       SEVERITY: unusable-option
%       TRIGGER: relaxFBA_cappedL1(model, param) with model.S = sparse([1 1]), b = 0,
%         c = [0; 0], lb = [1; 1], ub = [10; 10], csense = 'E', param =
%         struct('excludedMetabolites', true, 'excludedReactions', [true; true],
%         'toBeUnblockedReactions', zeros(2, 1)), gurobi
%       OBSERVED: (R2025a, 2026-12-08) stat 1 with v = [1; -1] and p = [0; 2]: the lower bound
%         of reaction 2 is relaxed. excludedReactions is read only inside `if 0` (lines
%         479-486); the code that runs excludes the bounds of excludedReactionLB and
%         excludedReactionUB only. relaxedFBA merges excludedReactions into these two options
%         before it calls this function, so its calls are not affected
%       EXPECTED: no bound of an excluded reaction is relaxed, as with excludedReactionLB =
%         excludedReactionUB = [true; true]: here the subproblem is infeasible (stat 0)
%       LINES: 479-486
%     - DEFECT: Status 3 at the first iteration stops with an error when printLevel > 0
%       SEVERITY: error
%       TRIGGER: relaxFBA_cappedL1(model, struct('toBeUnblockedReactions', zeros(3, 1),
%         'printLevel', 1)) with the chain model of this test, when the first subproblem LP
%         has status 3 (solveCobraLP gives it for ibm_cplex codes 5, 6, 10-12, 21 and 22, and
%         for linprog exit flag -1; observed with a stub solveCobraLP that returns status 3)
%       OBSERVED: (R2025a, 2026-12-08) "Unrecognized function or variable 'obj_new'." at line
%         316: it prints obj_new, error_obj and error_x, which only a subproblem of status 1
%         sets (lines 278-280)
%       EXPECTED: the solution of status 3 is returned with its warning, as with printLevel 0
%       LINES: 316
%
% Authors:
%     - Defects found for feature 20261113-142115-test-backfill-tiers, 2026-11-23.
%     - Written for feature 20261208-133922-blocker-batch-a, 2026-12-08 (the minLB and
%       toBeUnblockedReactions defects found on 2026-11-23 are fixed).

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testRelaxFBA_cappedL1'));
cd(fileDir);

% every subproblem of the DCA is an LP
solverPkgs = prepareTest('needsLP', true);
solverOK = changeCobraSolver(solverPkgs.LP{1}, 'LP', 0);
assert(solverOK == 1);

% the DCA starts from a random point: fix the generator and restore it at the end
rngState = rng;
rng(0);

feasTol = getCobraSolverParams('LP', 'feasTol');
% the LP solutions satisfy the constraints to the solver's feasibility tolerance; ten times
% that tolerance absorbs the sums of a few such residuals
tol = 10 * feasTol;

%% fixture: v1 = -v2 (S = [1 1]); v2 >= 1 forces v1 <= -1 below its lower bound 0

mLB = struct();
mLB.S = sparse([1 1]);
mLB.b = 0;
mLB.c = [1; 0];                 % minimise v1: pushes v1 down to its relaxed lower bound
mLB.lb = [0; 1];
mLB.ub = [10; 10];
mLB.csense = 'E';
% only the lower bound of reaction 1 may be relaxed
paramLB = struct();
paramLB.excludedMetabolites = true;
paramLB.excludedReactionLB = [false; true];
paramLB.excludedReactionUB = [true; true];
paramLB.printLevel = 0;

%% an omitted toBeUnblockedReactions means no reaction to unblock (zeros(n, 1))

rng(1);
solOmitted = relaxFBA_cappedL1(mLB, paramLB);
paramZeros = paramLB;
paramZeros.toBeUnblockedReactions = zeros(2, 1);
rng(1);
solZeros = relaxFBA_cappedL1(mLB, paramZeros);
% the same start gives the same result as the explicit default
assert(solOmitted.stat == 1);
assert(isequal(solOmitted, solZeros));
checkRelaxation(mLB, solOmitted, tol);

%% minLB: the default min(-max(ub), min(lb)) and a given value

% default: minLB = min(-10, 0) = -10, so minimising v1 relaxes its lower bound down to -10
sol = relaxFBA_cappedL1(mLB, paramLB);
assert(sol.stat == 1);
checkRelaxation(mLB, sol, tol);
assert(abs(sol.v(1) + 10) < tol);
assert(abs(sol.p(1) - 10) < tol);
% the excluded bounds and metabolite are not relaxed
assert(sol.p(2) == 0 && all(sol.q == 0) && sol.r == 0);

% a given minLB is kept: the relaxed lower bound lb - p, and so v1, stays >= minLB = -3
paramMin = paramLB;
paramMin.minLB = -3;
sol = relaxFBA_cappedL1(mLB, paramMin);
assert(sol.stat == 1);
checkRelaxation(mLB, sol, tol);
assert(sol.v(1) >= -3 - tol);
assert(abs(sol.v(1) + 3) < tol);
assert(abs(sol.p(1) - 3) < tol);

% minLB = -0.5 leaves no relaxation that reaches v1 <= -1: the subproblem is infeasible,
% so the solution is empty with status 0 and a warning
paramMin.minLB = -0.5;
lastwarn('');
sol = relaxFBA_cappedL1(mLB, paramMin);
assert(sol.stat == 0);
assert(isempty(sol.v) && isempty(sol.r) && isempty(sol.p) && isempty(sol.q));
assert(strcmp(lastwarn, 'Problem infeasible !'));

%% fixture: a chain -> A -> B ->, the middle reaction is blocked (lb = ub = 0)

mChain = struct();
mChain.S = sparse([1 -1 0; 0 1 -1]);
mChain.b = [0; 0];
mChain.c = [0; 0; 0];
mChain.lb = [-10; 0; -10];
mChain.ub = [10; 0; 10];
mChain.csense = 'EE';
unblockTol = feasTol * 100;     % the flux the function imposes on a reaction to unblock

%% toBeUnblockedReactions = 1 forces v2 >= feasTol*100 by relaxing its upper bound

% printLevel 1 prints the iteration table
sol = relaxFBA_cappedL1(mChain, struct('toBeUnblockedReactions', [0; 1; 0], 'printLevel', 1));
assert(sol.stat == 1);
checkRelaxation(mChain, sol, tol);
assert(sol.v(2) >= unblockTol - tol);
assert(sol.q(2) >= unblockTol - tol);

%% toBeUnblockedReactions = -1 forces v2 <= -feasTol*100 by relaxing its lower bound

sol = relaxFBA_cappedL1(mChain, struct('toBeUnblockedReactions', [0; -1; 0]));
assert(sol.stat == 1);
checkRelaxation(mChain, sol, tol);
assert(sol.v(2) <= -unblockTol + tol);
assert(sol.p(2) >= unblockTol - tol);

%% C*v >= d constraints, and a missing csense (all constraints are equalities)

mC = rmfield(mChain, 'csense');
mC.C = sparse([1 0 0]);
mC.d = 2;
mC.dsense = 'G';
sol = relaxFBA_cappedL1(mC, struct('toBeUnblockedReactions', zeros(3, 1)));
assert(sol.stat == 1);
checkRelaxation(mChain, sol, tol);
% v1 >= 2 holds (C is not relaxed) and goes through the chain, so v2 = v1 needs q2 >= 2
assert(mC.C * sol.v >= mC.d - tol);
assert(sol.q(2) >= 2 - tol);

% a csense of the wrong length is replaced by equalities, with a warning; printLevel 2 also
% displays the parameters
mC.csense = 'EEE';
lastwarn('');
sol = relaxFBA_cappedL1(mC, struct('toBeUnblockedReactions', zeros(3, 1), 'printLevel', 2));
assert(sol.stat == 1);
checkRelaxation(mChain, sol, tol);
assert(mC.C * sol.v >= mC.d - tol);
assert(contains(lastwarn, 'Length of csense is invalid'));

%% an unbounded subproblem stops with an error

% maxUB = Inf removes the cap on the relaxed upper bounds, and minimising -10*v1 gains more
% than relaxing the upper bounds of v1 and v2 costs
mUnb = struct('S', sparse([1 -1]), 'b', 0, 'c', [-10; 0], 'lb', [0; 0], 'ub', [10; 10], 'csense', 'E');
try
    relaxFBA_cappedL1(mUnb, struct('maxUB', Inf, 'toBeUnblockedReactions', zeros(2, 1)));
    error('testRelaxFBA_cappedL1:noError', 'an unbounded subproblem returned');
catch ME
    assert(strcmp(ME.message, 'Problem unbounded !'));
end

%% input checks: non-finite subgradients, inconsistent bounds, infinite data

% one reaction, one metabolite
m1 = struct('S', sparse(1), 'b', 0, 'c', 0, 'lb', 0, 'ub', 10, 'csense', 'E');
base1 = struct('toBeUnblockedReactions', 0);
% each case: the model, the parameter changes, the expected error message
cases = {
    m1, struct('gamma1', Inf), 'v_bar has non-finite entries'
    m1, struct('lambda1', Inf), 'r_bar has non-finite entries'
    m1, struct('alpha1', Inf), 'p_bar has non-finite entries'
    m1, struct('maxRelaxR', -1), 'bounds inconsistent'
    setfield(m1, 'S', sparse(Inf)), struct(), 'A has infinite entries'
    setfield(m1, 'b', Inf), struct(), 'rhs has infinite entries'
    setfield(m1, 'c', Inf), struct(), 'c has infinite entries'
    };
for k = 1:size(cases, 1)
    prm = base1;
    changes = fieldnames(cases{k, 2});
    for f = 1:numel(changes)
        prm.(changes{f}) = cases{k, 2}.(changes{f});
    end
    try
        relaxFBA_cappedL1(cases{k, 1}, prm);
        error('testRelaxFBA_cappedL1:noError', 'case %d returned', k);
    catch ME
        assert(strcmp(ME.message, cases{k, 3}), sprintf('case %d: %s', k, ME.message));
    end
end

% a non-finite q_bar alone: the random start is (v, r, p, q) = rand(4, 1) for this model;
% theta = 2/(p + q) with p < q zeroes p (p <= 1/theta) and keeps q (q > 1/theta), so
% alpha0*theta = realmax*theta overflows to Inf for q only
seed = 0;
rng(seed);
start = rand(4, 1);
while start(3) >= start(4)
    seed = seed + 1;
    rng(seed);
    start = rand(4, 1);
end
prm = base1;
prm.alpha0 = realmax;
prm.theta = 2 / (start(3) + start(4));
rng(seed);
try
    relaxFBA_cappedL1(m1, prm);
    error('testRelaxFBA_cappedL1:noError', 'a non-finite q_bar returned');
catch ME
    assert(strcmp(ME.message, 'q_bar has non-finite entries'));
end

%% a subproblem of status 3 (solution not proven optimal) returns its solution, status 3

% gurobi never returns status 3 for an LP: a stub solveCobraLP returns status 1 then 3, with
% a zero solution, so the second iteration ends the DCA with status 3
stubDir = tempname;
mkdir(stubDir);
fid = fopen(fullfile(stubDir, 'solveCobraLP.m'), 'w');
fprintf(fid, '%s\n', ...
    'function solution = solveCobraLP(LPproblem, varargin)', ...
    '% stub for testRelaxFBA_cappedL1: the next status of a global sequence, a zero solution', ...
    'global RELAXFBA_CAPPEDL1_STUB_STATUS', ...
    'solution.stat = RELAXFBA_CAPPEDL1_STUB_STATUS(1);', ...
    'RELAXFBA_CAPPEDL1_STUB_STATUS(1) = [];', ...
    'solution.origStat = 0;', ...
    'solution.full = zeros(numel(LPproblem.c), 1);', ...
    'solution.obj = 0;', ...
    'end');
fclose(fid);
global RELAXFBA_CAPPEDL1_STUB_STATUS
RELAXFBA_CAPPEDL1_STUB_STATUS = [1, 3];
addpath(stubDir, '-begin');
lastwarn('');
try
    sol = relaxFBA_cappedL1(mChain, struct('toBeUnblockedReactions', zeros(3, 1), 'printLevel', 1));
    stubError = [];
catch stubError
end
rmpath(stubDir);
rmdir(stubDir, 's');
clear global RELAXFBA_CAPPEDL1_STUB_STATUS
if ~isempty(stubError)
    rethrow(stubError);
end
assert(sol.stat == 3);
assert(isequal(sol.v, zeros(3, 1)) && isequal(sol.r, zeros(2, 1)));
assert(isequal(sol.p, zeros(3, 1)) && isequal(sol.q, zeros(3, 1)));
assert(strcmp(lastwarn, 'Numerical issues with final solution, may not be optimal !'));

% restore the random generator
rng(rngState);

% change the directory
cd(currentDir)

function checkRelaxation(model, sol, tol)
% S*v + r = b (equalities), lb - p <= v <= ub + q, p >= 0 and q >= 0, to the tolerance
assert(norm(model.S * sol.v + sol.r - model.b, inf) < tol);
assert(all(sol.v >= model.lb - sol.p - tol));
assert(all(sol.v <= model.ub + sol.q + tol));
assert(all(sol.p >= -tol) && all(sol.q >= -tol));
end
