% The COBRAToolbox: testBasicSolution.m
%
% Purpose:
%     - Test that solveCobraLP reports the kind of solution it returns
%       (solution.solutionType), returns a basic (vertex) solution when the
%       parameter basicSolution is 1, errors when the solver cannot give
%       one, and labels the gurobi method with Gurobi's numbering
%
% Function under test:
%     src/base/solvers/solveCobraLP.m
%     src/base/solvers/mosek/parseMskResult.m
%
% Tier (Constitution III-Coverage):
%     Tier 3 - optimisation; ecoli_core_model FBA. Solution types, labels and
%     error identifiers are asserted exactly. Sections for a solver that is
%     not installed are skipped.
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
fileDir = fileparts(which('testBasicSolution'));
cd(fileDir);

solvers = prepareTest('needsLP', true, 'useSolversIfAvailable', {'gurobi', 'mosek', 'glpk', 'pdco', 'dqqMinos'});

S = load('ecoli_core_model.mat');
LP = buildOptProblemFromModel(S.model);

%% (a) every available LP solver reports one of the three solution types
expected = struct('glpk', 'basic', 'dqqMinos', 'basic', 'pdco', 'interior');
for k = 1:numel(solvers.LP)
    if ~changeCobraSolver(solvers.LP{k}, 'LP', 0)
        continue
    end
    sol = solveCobraLP(LP);
    assert(isfield(sol, 'solutionType') && any(strcmp(sol.solutionType, {'basic', 'interior', 'unknown'})));
    if isfield(expected, solvers.LP{k})
        assert(strcmp(sol.solutionType, expected.(solvers.LP{k})));
    end
end

%% (b) gurobi: barrier with crossover off is interior; basicSolution = 1 makes it basic
if any(strcmp(solvers.LP, 'gurobi')) && changeCobraSolver('gurobi', 'LP', 0)
    sol = solveCobraLP(LP, 'Method', 2, 'Crossover', 0);
    assert(sol.stat == 1 && strcmp(sol.solutionType, 'interior'));
    sol = solveCobraLP(LP, 'Method', 2, 'Crossover', 0, 'basicSolution', 1);
    assert(sol.stat == 1 && strcmp(sol.solutionType, 'basic'));
    assert(isfield(sol.basis, 'vbasis') && ~isempty(sol.basis.vbasis));

    %% (e) gurobi method labels, from Method and from lpmethod
    labels = {'automatic', 'primal simplex', 'dual simplex', 'barrier', 'concurrent', ...
        'deterministic concurrent', 'deterministic concurrent simplex'};
    methods = -1:5;
    for k = 1:numel(methods)
        sol = solveCobraLP(LP, 'Method', methods(k));
        assert(strcmp(sol.lpmethod, labels{k}));
    end
    names = {'AUTOMATIC', 'PRIMAL', 'DUAL', 'BARRIER', 'CONCURRENT', 'DETERMINISTIC_CONCURRENT'};
    for k = 1:numel(names)
        sol = solveCobraLP(LP, 'lpmethod', names{k});
        assert(strcmp(sol.lpmethod, labels{k}));
    end
    sol = solveCobraLP(LP);
    assert(strcmp(sol.lpmethod, 'automatic'));
end

%% (c) mosek: interior-point solution by default, basic on request
if any(strcmp(solvers.LP, 'mosek')) && changeCobraSolver('mosek', 'LP', 0)
    sol = solveCobraLP(LP);
    assert(sol.stat == 1 && strcmp(sol.solutionType, 'interior'));
    sol = solveCobraLP(LP, 'basicSolution', 1);
    assert(sol.stat == 1 && strcmp(sol.solutionType, 'basic'));
end

%% (d) a solver without a basis: identified error
if any(strcmp(solvers.LP, 'pdco')) && changeCobraSolver('pdco', 'LP', 0)
    try
        solveCobraLP(LP, 'basicSolution', 1);
        error('testBasicSolution:noError', 'basicSolution = 1 with pdco did not error.');
    catch ME
        assert(strcmp(ME.identifier, 'COBRA:solveCobraLP:basicSolutionUnavailable'));
    end
end

cd(currentDir)
