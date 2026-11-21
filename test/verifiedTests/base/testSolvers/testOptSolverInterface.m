% The COBRAToolbox: testOptSolverInterface.m
%
% Purpose:
%     - Tests the solvers optSolver_gurobi and optSolver_mosek (optSolver through the optsolver_solve MEX
%       gateway, built only for RunMat) against reference results recorded with the vendor interfaces gurobi and
%       mosek in MATLAB (optSolverReference.mat, written by
%       specs/20261115-173718-runmat-testall-optsolver/research/recordOptSolverReference.m).
%     - For each available optSolver solver and each problem: the canonical status equals the reference; for
%       optimal problems the objective equals the reference, x equals it where the optimum is unique, and the
%       returned primal and dual values satisfy the optimality conditions (A*x + s = b on equality rows, bounds,
%       stationarity osense*c (+ F*x) - A'*y - w = 0) within the feasibility tolerance.
%     - origStat and origStatText are filled in.
%     - A memory limit far below the problem's need returns stat -1 instead of ending the process (Gurobi only;
%       MOSEK 11.2 has no memory-limit parameter).
%     - In MATLAB the optSolver solvers are unavailable, so prepareTest skips this test.
%
% Functions under test:
%     solveCobraLP, solveCobraQP (optSolver branches), solveOptSolverProblem, mapSolverStatus
%
% Tier (Constitution III-Coverage):
%     Tier 3 - solver-backed; runs only under RunMat with the optsolver_solve MEX gateway.
%
% Authors:
%     - Feature 20261115-173718-runmat-testall-optsolver (T014), 2026-11-15.

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testOptSolverInterface'));
cd(fileDir);

solvers = prepareTest('needsLP', true, 'useSolversIfAvailable', {'optSolver_gurobi', 'optSolver_mosek'}, ...
    'requireOneSolverOf', {'optSolver_gurobi', 'optSolver_mosek'});

fixture = load('optSolverReference.mat');
problems = fixture.problems;
reference = fixture.reference;
feasTol = getCobraSolverParams('LP', 'feasTol');
uniqueOptimum = {'lpFeasible', 'qpConstrained', 'qpEcoliCoreRegularised'};

for solverName = {'optSolver_gurobi', 'optSolver_mosek'}
    if ~any(strcmp(solvers.LP, solverName{1}))
        continue
    end
    vendor = strrep(solverName{1}, 'optSolver_', '');
    for k = 1:numel(problems)
        problem = problems(k).problem;
        isRef = strcmp({reference.name}, problems(k).name) & strcmp({reference.solver}, vendor);
        ref = reference(isRef);
        if strcmp(problems(k).type, 'LP')
            sol = solveCobraLP(problem, 'solver', solverName{1}, 'printLevel', 0);
            F = sparse(size(problem.A, 2), size(problem.A, 2));
            linearTerm = problem.osense * problem.c;
        else
            if ~any(strcmp(solvers.QP, solverName{1}))
                continue
            end
            sol = solveCobraQP(problem, 'solver', solverName{1}, 'printLevel', 0);
            F = problem.F;
            linearTerm = problem.osense * problem.c;
        end
        fprintf('%-24s %-17s stat=%2d (reference %2d) %s\n', problems(k).name, solverName{1}, sol.stat, ...
            ref.stat, char(sol.origStatText));
        assert(sol.stat == ref.stat);
        assert(~isempty(sol.origStat));
        assert(~isempty(sol.origStatText));
        if sol.stat == 1
            scale = max(1, abs(ref.f));
            assert(abs(sol.obj - ref.f) <= 1e-6 * scale);
            if any(strcmp(uniqueOptimum, problems(k).name))
                assert(norm(sol.full - ref.x, inf) <= 1e-4);
            end
            x = sol.full;
            isE = problem.csense == 'E';
            isL = problem.csense == 'L';
            isG = problem.csense == 'G';
            r = problem.A * x - problem.b;
            assert(all(abs(r(isE)) <= 10 * feasTol));
            assert(all(r(isL) <= 10 * feasTol));
            assert(all(r(isG) >= -10 * feasTol));
            assert(all(x >= problem.lb - 10 * feasTol) && all(x <= problem.ub + 10 * feasTol));
            stationarity = linearTerm + F * x - problem.A' * sol.dual - sol.rcost;
            assert(norm(stationarity, inf) <= 1e-6 * max(1, norm(linearTerm, inf)));
        end
    end
end

% memory limit (Gurobi): far below the need of the E. coli core FBA, the solve returns a status
if any(strcmp(solvers.LP, 'optSolver_gurobi'))
    isFBA = strcmp({problems.name}, 'lpEcoliCoreFBA');
    sol = solveCobraLP(problems(isFBA).problem, 'solver', 'optSolver_gurobi', 'printLevel', 0, ...
        'memLimitGB', 1e-6);
    fprintf('memory limit: stat=%d %s\n', sol.stat, char(sol.origStatText));
    assert(sol.stat == -1);
end

% change the directory back
cd(currentDir);
