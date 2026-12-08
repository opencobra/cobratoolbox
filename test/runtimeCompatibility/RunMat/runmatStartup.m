function runmatStartup()
% Sets up The COBRA Toolbox for a RunMat session, in place of a personal MATLAB startup.m. RunMat runs no
% start-up file of its own, so a RunMat script (for example the one runTestAllRunMat.sh writes) calls this first.
%
% USAGE:
%
%    runmatStartup()
%
% It
%
%    1. adds the toolbox root (three folders above this file) to the path;
%    2. adds `$OPTSOLVER_MEX_DIR` (default `$HOME/.cache/cobratoolbox/optSolver`) when it holds the
%       `optsolver_solve` MEX file built by `src/base/solvers/optSolver/buildOptSolverMex.sh`;
%    3. adds `$COBRA_MODELS_DIR` and its subfolders when that folder exists;
%    4. runs `initCobraToolbox(false, 'runmat')`;
%    5. unless `COBRA_RUNMAT_NO_SOLVERS=1`, selects `optSolver_gurobi` for LP and QP and `optSolver_mosek` for CLP
%       where they are installed, and falls back to `pdco` for LP and QP where nothing is selected;
%    6. prints one line per problem type naming the solver selected, or why none is.
%
% Machine-specific values come from environment variables, which runTestAllRunMat.sh sets from the local
% configuration (template: runmat.env.template in this folder). A missing value is named and the start-up carries
% on.
%
% .. Author: - Feature 20261115-173718-runmat-testall-optsolver (T007).

global SOLVERS
global CBT_LP_SOLVER
global CBT_QP_SOLVER
global CBT_CLP_SOLVER
global CBT_MILP_SOLVER

thisFile = which('runmatStartup');
cbtDir = fileparts(fileparts(fileparts(fileparts(thisFile))));
addpath(cbtDir);
fprintf(' > runmatStartup: toolbox root %s\n', cbtDir);

mexDir = getenv('OPTSOLVER_MEX_DIR');
if isempty(mexDir)
    mexDir = fullfile(getenv('HOME'), '.cache', 'cobratoolbox', 'optSolver');
end
hasMex = false;
if exist(mexDir, 'dir') == 7
    hasMex = ~isempty(dir(fullfile(mexDir, 'optsolver_solve.mex*')));
end
if ~hasMex
    fprintf(' > runmatStartup: no optsolver_solve MEX file in %s; optSolver solvers unavailable.\n', mexDir);
else
    addpath(mexDir);
    fprintf(' > runmatStartup: optsolver_solve from %s\n', mexDir);
end

modelsDir = getenv('COBRA_MODELS_DIR');
if isempty(modelsDir)
    fprintf(' > runmatStartup: COBRA_MODELS_DIR not set; external models not added.\n');
elseif exist(modelsDir, 'dir') == 7
    addpath(genpath(modelsDir));
else
    fprintf(' > runmatStartup: COBRA_MODELS_DIR %s does not exist; external models not added.\n', modelsDir);
end

initCobraToolbox(false, 'runmat');

if strcmp(getenv('COBRA_RUNMAT_NO_SOLVERS'), '1')
    fprintf(' > runmatStartup: COBRA_RUNMAT_NO_SOLVERS=1; optSolver solvers not selected.\n');
else
    selectIfInstalled('optSolver_gurobi', 'LP');
    selectIfInstalled('optSolver_gurobi', 'QP');
    selectIfInstalled('optSolver_mosek', 'CLP');
end
% Fallback: where no solver is selected for LP or QP (for example before the optsolver_solve gateway is built),
% use pdco, which is written in the MATLAB language and needs no MEX interface.
if isempty(CBT_LP_SOLVER)
    selectIfInstalled('pdco', 'LP');
end
if isempty(CBT_QP_SOLVER)
    selectIfInstalled('pdco', 'QP');
end

fprintf(' > runmatStartup: LP solver   %s\n', solverText(CBT_LP_SOLVER));
fprintf(' > runmatStartup: QP solver   %s\n', solverText(CBT_QP_SOLVER));
fprintf(' > runmatStartup: CLP solver  %s\n', solverText(CBT_CLP_SOLVER));
fprintf(' > runmatStartup: MILP solver %s\n', solverText(CBT_MILP_SOLVER));
if isempty(SOLVERS)
    fprintf(' > runmatStartup: the solver registry is empty; initCobraToolbox did not finish.\n');
end
end

function selectIfInstalled(solverName, problemType)
% Select solverName for problemType when the registry lists it as installed; otherwise say why not.
%
% USAGE:
%    selectIfInstalled(solverName, problemType)
%
% INPUTS:
%    solverName:    solver name in the COBRA solver registry
%    problemType:   'LP', 'QP' or 'CLP'

global SOLVERS
if ~isstruct(SOLVERS) || ~isfield(SOLVERS, solverName)
    fprintf(' > runmatStartup: %s is not in the solver registry; %s solver left unchanged.\n', ...
        solverName, problemType);
    return
end
if ~SOLVERS.(solverName).installed
    fprintf(' > runmatStartup: %s is not installed; %s solver left unchanged.\n', solverName, problemType);
    return
end
solverOK = changeCobraSolver(solverName, problemType, 0, 1);
if ~solverOK
    fprintf(' > runmatStartup: %s failed validation for %s; %s solver left unchanged.\n', ...
        solverName, problemType, problemType);
end
end

function text = solverText(solverName)
% Name of the selected solver, or a note that none is selected.
%
% USAGE:
%    text = solverText(solverName)
%
% INPUT:
%    solverName:   value of a CBT_*_SOLVER global
%
% OUTPUT:
%    text:         solverName, or '(none)'

if isempty(solverName)
    text = '(none)';
else
    text = char(solverName);
end
end
