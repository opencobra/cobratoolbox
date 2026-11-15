% recordOptSolverReference: record reference results for testOptSolverInterface (research R7, task T013).
%
% Run in MATLAB with Gurobi and MOSEK installed and the toolbox initialised. Solves a small set of LPs and QPs with
% `gurobi` and `mosek` through their vendor MATLAB interfaces (solveCobraLP / solveCobraQP) and saves the problems
% and the results to test/verifiedTests/base/testSolvers/optSolverReference.mat. Under RunMat,
% testOptSolverInterface solves the same problems with optSolver_gurobi and optSolver_mosek and compares.
% The fixture is a COBRA test file; it is never sent to the RunMat repository (clean room).
%
% Feature 20261115-173718-runmat-testall-optsolver.

global CBTDIR
outFile = fullfile(CBTDIR, 'test', 'verifiedTests', 'base', 'testSolvers', 'optSolverReference.mat');

problems = struct('name', cell(0, 1), 'type', cell(0, 1), 'problem', cell(0, 1));

% LP 1: feasible, maximise x1 + x2 subject to x1 + 2 x2 <= 4, 3 x1 + x2 <= 6, 0 <= x <= 10
lp = struct('A', sparse([1 2; 3 1]), 'b', [4; 6], 'c', [1; 1], 'lb', [0; 0], 'ub', [10; 10], ...
    'csense', ['L'; 'L'], 'osense', -1);
problems(end + 1) = struct('name', 'lpFeasible', 'type', 'LP', 'problem', lp);

% LP 2: infeasible, x1 + x2 = 1 and x1 + x2 = 2
lp = struct('A', sparse([1 1; 1 1]), 'b', [1; 2], 'c', [1; 0], 'lb', [0; 0], 'ub', [10; 10], ...
    'csense', ['E'; 'E'], 'osense', 1);
problems(end + 1) = struct('name', 'lpInfeasible', 'type', 'LP', 'problem', lp);

% LP 3: unbounded, maximise x1 subject to x1 - x2 >= 0 with x unbounded above
lp = struct('A', sparse([1 -1]), 'b', 0, 'c', [1; 0], 'lb', [0; 0], 'ub', [Inf; Inf], ...
    'csense', 'G', 'osense', -1);
problems(end + 1) = struct('name', 'lpUnbounded', 'type', 'LP', 'problem', lp);

% LP 4: flux balance analysis of the E. coli core model (maximise the biomass reaction)
model = getDistributedModel('ecoli_core_model.mat');
nMets = size(model.S, 1);
lp = struct('A', sparse(model.S), 'b', zeros(nMets, 1), 'c', double(model.c), 'lb', model.lb, ...
    'ub', model.ub, 'csense', repmat('E', nMets, 1), 'osense', -1);
problems(end + 1) = struct('name', 'lpEcoliCoreFBA', 'type', 'LP', 'problem', lp);

% QP 1: minimise (x1 - 1)^2 + (x2 - 2)^2 = 0.5 x'(2I)x - [2 4]x + 5, subject to x1 + x2 <= 2, x >= 0
qp = struct('A', sparse([1 1]), 'b', 2, 'c', [-2; -4], 'F', 2 * speye(2), 'lb', [0; 0], 'ub', [10; 10], ...
    'csense', 'L', 'osense', 1);
problems(end + 1) = struct('name', 'qpConstrained', 'type', 'QP', 'problem', qp);

% QP 2: E. coli core FBA with a small 2-norm regularisation of the fluxes, biomass fixed at 90% of its optimum
qp = lp;
fbaSol = solveCobraLP(lp, 'solver', 'gurobi');
qp.A = [lp.A; sparse(double(model.c'))];
qp.b = [lp.b; 0.9 * fbaSol.obj];
qp.csense = [lp.csense; 'G'];
qp.c = zeros(size(lp.c));
qp.F = 1e-3 * speye(numel(lp.c));
qp.osense = 1;
problems(end + 1) = struct('name', 'qpEcoliCoreRegularised', 'type', 'QP', 'problem', qp);

vendors = {'gurobi', 'mosek'};
reference = struct('name', cell(0, 1), 'solver', cell(0, 1), 'stat', cell(0, 1), 'f', cell(0, 1), ...
    'x', cell(0, 1), 'y', cell(0, 1), 'w', cell(0, 1), 'origStat', cell(0, 1));
for k = 1:numel(problems)
    for v = 1:numel(vendors)
        if strcmp(problems(k).type, 'LP')
            sol = solveCobraLP(problems(k).problem, 'solver', vendors{v}, 'printLevel', 0);
        else
            sol = solveCobraQP(problems(k).problem, 'solver', vendors{v}, 'printLevel', 0);
        end
        reference(end + 1) = struct('name', problems(k).name, 'solver', vendors{v}, 'stat', sol.stat, ...
            'f', sol.obj, 'x', sol.full, 'y', sol.dual, 'w', sol.rcost, 'origStat', sol.origStat); %#ok<SAGROW>
        fprintf('%-24s %-7s stat=%2d f=%.10g\n', problems(k).name, vendors{v}, sol.stat, sol.obj);
    end
end

versions = struct('matlab', version(), 'gurobi', '', 'mosek', '');
gurobiVersion = gurobi_read_version();
versions.gurobi = gurobiVersion;
[~, mosekResult] = mosekopt('version echo(0)');
versions.mosek = sprintf('%d.%d.%d', mosekResult.version.major, mosekResult.version.minor, ...
    mosekResult.version.revision);
recorded = char(datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyy-MM-dd''T''HH:mm:ss''Z'''));
save(outFile, 'problems', 'reference', 'versions', 'recorded');
fprintf('Saved %s\n', outFile);

function v = gurobi_read_version()
% Gurobi version from a trivial model solved with the vendor interface.
result = gurobi(struct('A', sparse(1, 1), 'obj', 0, 'rhs', 0, 'sense', '=', 'lb', 0, 'ub', 1), ...
    struct('OutputFlag', 0));
v = sprintf('%d.%d.%d', result.versioninfo.major, result.versioninfo.minor, result.versioninfo.technical);
end
