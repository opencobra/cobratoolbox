function solution = solveCobraLP(LPproblem, varargin)
% Solves constraint-based LP problems
%
% USAGE:
%
%    solveCobraLP(LPproblem, varargin)
%
% INPUT:
%    LPproblem:     Structure containing the following fields describing the LP problem to be solved
%
%                     * .A - m x n linear constraint matrix
%                     * .b - m x 1 right hand sider vector for constraint A*x = b
%                     * .c - n x 1 linear objective coefficient vector
%                     * .lb - n x 1 lower bound vector for lb <= x
%                     * .ub - n x 1 upper bound vector for       x <= ub
%                     * .osense - scalar objective sense (-1 means maximise (default), 1 means minimise)
%                     * .csense - m x 1 character array of constraint senses, one for each row in A
%                                 must be either ('E', equality, 'G' greater than, 'L' less than).
%                     * .S - (optional) m x n stoichiometric matrix, used as `.A`
%                       if `.A` is not provided
%                     * .modelID - (optional) identifier string for the problem,
%                       used e.g. as the MPS filename by solvers that write an
%                       MPS file (default: `'aModelID'`)
%                     * .names - (optional) structure with fields for constraint/
%                       variable names passed on to solvers that support them
%                       (default: `[]`)
%                     * .basis - (optional) warm-start LP basis; if present, it
%                       is copied to `.LPBasis` before calling the `cplex_direct`
%                       solver interface
%
% OPTIONAL INPUTS:
%    varargin:      Additional parameters either as parameter struct, or as
%                   parameter/value pairs. A combination is possible, if
%                   the parameter struct is either at the beginning or the
%                   end of the optional input.
%                   All fields of the struct which are not COBRA parameters
%                   (see `getCobraSolverParamsOptionsForType`) for this
%                   problem type will be passed on to the solver in a
%                   solver specific manner. Some optional parameters which
%                   can be passed to the function as parameter value pairs,
%                   or as part of the options struct are listed below:
%
%    printLevel:    Printing level
%
%                     * 0 - Silent (Default)
%                     * 1 - Warnings and Errors
%                     * 2 - Summary information
%                     * 3 - More detailed information
%                     * > 10 - Pause statements, and maximal printing (debug mode)
%
%    saveInput:     Saves LPproblem to filename specified in field.
%                   i.e. parameters.saveInput = 'LPproblem.mat';
%
%    minNorm:       {(0), scalar , `n x 1` vector}, where `[m, n] = size(S)`;
%                   If not zero then, minimise the Euclidean length
%                   of the solution to the LP problem. minNorm ~1e-6 should be
%                   high enough for regularisation yet maintain the same value for
%                   the linear part of the objective. However, this should be
%                   checked on a case by case basis, by optimization with and
%                   without regularisation.
%
%    primalOnly:    {(0), 1}; 1 = only return the primal vector (lindo solvers)
%
%    zeroNoise:     {0, (1)}; 1 = set to exactly zero the entries of an optimal
%                   primal solution that the tolerances of the solve cannot tell
%                   apart from zero (see zeroSolutionNoise). Behaviour change
%                   (2026): on by default; 0 returns the solver's vector unchanged.
%
%    basicSolution: {(0), 1}; 1 = return a basic (vertex) solution: crossover is
%                   not disabled (gurobi, cplex), mosek returns its basic solution,
%                   simplex solvers are unchanged; any other solver errors with
%                   'COBRA:solveCobraLP:basicSolutionUnavailable'.
%
%    solverParams:  solver-specific parameter structure with field names
%                   that match exactly those in that solvers matlab interface.
%
%
% OUTPUT:
%    solution:      Structure containing the following fields describing a LP solution:
%                     * .full:         Full LP solution vector
%                     * .obj:          Objective value
%                     * .rcost:        Reduced costs, dual solution to :math:`lb <= v <= ub`
%                     * .dual:         dual solution to `A*v ('E' | 'G' | 'L') b`
%                     * .solver:       Solver used to solve LP problem
%                     * .lpmethod:    Algorithm used by solver to solve LP problem
%                     * .stat:         Solver status in standardized form
%
%                       * 0 - Infeasible problem
%                       * 1 - Optimal solution
%                       * 2 - Unbounded solution
%                       * 3 - Almost optimal solution
%                       * -1 - Some other problem (timelimit, numerical problem etc)
%                     * .origStat:         Original status returned by the specific solver
%                     * .origStatText:     Original status text returned by the specific solver
%                     * .time:         Solve time in seconds
%                     * .basis:        (optional) LP basis corresponding to solution
%                     * .zeroNoise:    report of the noise zeroing (see zeroSolutionNoise),
%                       with `.applied` false when it was not applied
%                     * .solutionType: 'basic', 'interior' or 'unknown', as reported by the solver
%
% NOTE:
%           Optional parameters can also be set through the
%           solver can be set through `changeCobraSolver('LP', value)`;
%           `changeCobraSolverParams('LP', 'parameter', value)` function. This
%           includes the minNorm and the `printLevel` flags.
%
% EXAMPLE:
%
%    %Optional parameters can be entered in three different ways {A,B,C}
%
%    %A) as a problem specific parameter followed by parameter value:
%    [solution] = solveCobraLP(LP, 'printLevel', 1);
%    [solution] = solveCobraLP(LP, 'printLevel', 1, 'feasTol', 1e-8);
%
%    %B) as a parameters structure with field names specific to a specific solver
%    [solution] = solveCobraLP(LPCoupled, parameters);
%
%    %C) as parameter followed by parameter value, with a parameter structure
%    %with field names specific to a particular solvers internal parameter,
%    %fields as the LAST argument
%    [solution] = solveCobraLP(LPCoupled, 'printLevel', 1, 'feasTol', 1e-6, parameters);
%
% .. Authors:
%       - Markus Herrgard, 08/29/06
%       - Ronan Fleming, 11/12/08 'cplex_direct' allows for more refined control
%       of cplex than tomlab tomrun
%       - Ronan Fleming, 04/25/09 Option to minimise the Euclidean Norm of internal
%       fluxes using either 'cplex_direct' solver or 'pdco'
%       - Jan Schellenberger, 09/28/09 Changed header to be much simpler.  All parameters
%       now accessed through changeCobraSolverParams(LP, parameter,value)
%       - Richard Que, 11/30/09 Changed handling of optional parameters to use
%       getCobraSolverParams().
%       - Ronan Fleming, 12/07/09 Commenting of input/output
%       - Ronan Fleming, 21/01/10 Not having second input, means use the parameters as specified in the
%       global paramerer variable, rather than 'default' parameters
%       - Steinn Gudmundsson, 03/03/10 Added support for the Gurobi solver
%       - Ronan Fleming, 01/24/01 Now accepts an optional parameter structure with nonstandard
%       solver specific parameter options
%       - Tim Harrington, 05/18/12 Added support for the Gurobi 5.0 solver
%       - Ronan Fleming, 07/04/13 Reinstalled support for optional parameter structure

global CBTDIR % process arguments etc
global MINOS_PATH

% --- optional explicit solver state (feature 015-solver-spine-hardening, US3) ---
% When a CobraSolverState snapshot is supplied as the name-value pair
% 'cobraSolverState', its selection and parameters are installed into the
% CBT_*_SOLVER / CBT_*_PARAMS globals for the duration of this solve and
% restored on exit, so the solve is sourced from that explicit state rather
% than the ambient globals (identical precedence: caller varargin > state >
% defaults). Absent (default) => today's globals-driven behaviour. Detected by
% a varargin scan and gated with exist/isempty, not nargin (constitution VII-D).
explicitSolverState = [];
keepStateArg = true(size(varargin));
for stateArgIndex = 1:numel(varargin) - 1
    if ischar(varargin{stateArgIndex}) && strcmpi(varargin{stateArgIndex}, 'cobraSolverState')
        explicitSolverState = varargin{stateArgIndex + 1};
        keepStateArg([stateArgIndex, stateArgIndex + 1]) = false;
    end
end
varargin = varargin(keepStateArg);
if exist('explicitSolverState', 'var') && ~isempty(explicitSolverState)
    savedSolverState = CobraSolverState.get();
    restoreSolverState = onCleanup(@() CobraSolverState.restore(savedSolverState));
    CobraSolverState.restore(explicitSolverState);
end
% -------------------------------------------------------------------------------

% gets the problem type and solver specific parameters
[problemTypeParams, solverParams] = parseSolverParameters('LP',varargin{:});

% set the solver
solver = problemTypeParams.solver;

% check solver compatibility with minNorm option
if isfield(problemTypeParams,'minNorm')
    if ~isempty(problemTypeParams.minNorm) && problemTypeParams.minNorm~=0
        if ~any(strcmp(solver, {'cplex_direct'}))
            error(['Solver is ' solver ' but minNorm only works for LP solver ''cplex_direct'' from this interface, use optimizeCbModel for other solvers.'])
        end
    end
end

% save Input if selected
if ~isempty(problemTypeParams.saveInput)
    fileName = problemTypeParams.saveInput;
    if ~find(regexp(fileName, '.mat'))
        fileName = [fileName '.mat'];
    end
    disp(['Saving LPproblem in ' fileName]);
    save(fileName, 'LPproblem')
end

% support for lifting of ill-scaled models
if isfield(solverParams,'lifting') && solverParams.lifting == 1
    largeNb = 1e4;  % suitable for double precision solvers
    [LPproblem] = reformulate(LPproblem, largeNb, printLevel);
end

% assume constraint matrix is S if no A provided.
if ~isfield(LPproblem, 'A') && isfield(LPproblem, 'S')
    LPproblem.A = LPproblem.S;
end

% assume constraint A*v = b if csense not provided
if isfield(LPproblem, 'csense')
    bool = LPproblem.csense == 'E' | LPproblem.csense == 'G' | LPproblem.csense == 'L';
    if any(~bool)
        error('Incorrect formulation of LPproblem.csense \n%s','LPproblem.csense must be an m x 1 character array containing the constraint sense {''E'',''L'',''G''} corresponding to each row of LPproblem.A')
    end
else
    % if csense is not declared in the model, assume that all
    % constraints are equalities.
    LPproblem.csense(1:size(LPproblem.A,1), 1) = 'E';
end

% assume constraint S*v = 0 if b not provided
if ~isfield(LPproblem, 'b')
    warning('LP problem has no defined b in S*v=b. b should be defined, for now we assume b=0')
    LPproblem.b = zeros(size(LPproblem.A, 1), 1);
end

% assume max c'v s.t. S v = b if osense not provided
if ~isfield(LPproblem, 'osense')
    LPproblem.osense = -1;
end

if ~isfield(LPproblem, 'modelID')
    LPproblem.modelID = 'aModelID';
end
if ~isfield(LPproblem, 'names')
    LPproblem.names = [];
end

%too time consuming
% if any(~isfinite(LPproblem.A),'all')
%     [I,J]=find(~isfinite(LPproblem.A))
%     error('LPproblem.A has infinite entries')
% end
% if any(~isfinite(LPproblem.b))
%     [I,J]=find(~isfinite(LPproblem.b))
%     error('LPproblem.b has infinite entries')
% end
% if any(~isfinite(LPproblem.c))
%     [I,J]=find(~isfinite(LPproblem.c))
%     error('LPproblem.c has infinite entries')
% end

            
% extract the problem from the structure
[A, b, c, lb, ub, csense, osense, modelID, names] = deal(sparse(LPproblem.A), LPproblem.b, LPproblem.c, LPproblem.lb, LPproblem.ub, LPproblem.csense, LPproblem.osense, LPproblem.modelID,LPproblem.names);

if isfield(LPproblem,'basis') && ~isempty(LPproblem.basis)
    basis = LPproblem.basis;
else
    basis = [];
end

if strcmp(solver,'ibm_cplex') %debug
    CplexLPproblem = buildCplexProblemFromCOBRAStruct(LPproblem);
end

if ~any(strcmp(solver,{'cplex_direct','dqqMinos','quadMinos','mps','optarrow'}))
    %clear the problem structure so it does not interfere later
    clear LPproblem
end

% defaults in case the solver does not return anything
f = [];
x = [];
y = [];
w = [];
stat = 0;
origStat = [];
origStatText = [];
lpmethod = '';
solutionType = 'unknown';

t_start = clock;
if isempty(solver)
    error('Default LP solver not selected. Initialise the COBRA Toolbox with: initCobraToolbox')
end

% a basic (vertex) solution on request: only from solvers that can give one
basicSolution = isfield(problemTypeParams, 'basicSolution') && ~isempty(problemTypeParams.basicSolution) ...
    && problemTypeParams.basicSolution;
if basicSolution && ~any(strcmp(solver, {'gurobi', 'mosek', 'ibm_cplex', 'cplexlp', 'tomlab_cplex', 'cplex_direct', ...
        'glpk', 'dqqMinos', 'quadMinos', 'lp_solve'}))
    error('COBRA:solveCobraLP:basicSolutionUnavailable', ...
        'solveCobraLP: basicSolution = 1 is not available with the solver %s, which does not return a basic solution.', solver);
end

switch solver
    case 'opti'
        if verLessThan('matlab', '8.4')
            error('OPTI is not compatible with a version of MATLAB later than 2014b.');
        end

        if isunix
            error('OPTI is not compatible with UNIX systems (macOS or Linux).')
        else
            error('The OPTI interface is a legacy interface and is currently not maintained.');
        end

        % J. Currie and D. I. Wilson, "OPTI: Lowering the Barrier Between Open
        % Source Optimizers and the Industrial MATLAB User," Foundations of
        % Computer-Aided Process Operations, Georgia, USA, 2012
        % option to call solvers provided by OPTI TB for MATLAB from
        % http://www.i2c2.aut.ac.nz/Wiki/OPTI/index.php
        % OPTI supports: CLP, CSDP, DSDP, GLPK, LP_SOLVE, OOQP and SCIP
        % since solveCobraLP already includes calls to LP_SOLVE and GLPK, they
        % will not be included. In case the solver is not specified by user,
        % opti auto selects the solver depending on problem type
        % if parametersStructureFlag
        %     opts = setupOPTIoptions(parametersStructureFlag,directParamStruct);
        % else
        %     opts = setupOPTIoptions(printLevel,optTol,...
        %     OPTIsolver,OPTIalgorithm);
        % end
        % if ~isempty(fieldnames(solverParams))
        %     opts = setupOPTIoptions(solverParams, 'printLevel', printLevel, ...
        %                                     'optTol', optTol);
        % else
        %     opts = setupOPTIoptions('printLevel', printLevel, ...
        %                                     'optTol', optTol);
        % end

        % auto = 0;
        % switch opts.solver
        %     case 'clp'
        %         % https://projects.coin-or.org/Clp
        %         % set CLP method  - options
        %         % 1. automatic
        %         % 2. barrier
        %         % 3. primalsimplex - primal simplex
        %         % 4. dualsimplex - dual simplex
        %         % 5. primalsimplexorsprint - primal simplex or sprint
        %         % 6. barriernocross - barrier without simplex crossover
        %         % opts.solver = [];
        %         % setup problem for OPTI based solver
        %         [f, A, rl, ru] = setupOPTIproblem(c, A, b, osense, csense, 'clp');
        %         % solve optimization problem
        %         [x, obj, exitflag, info] = ...
        %         opti_clp([], f, A, rl, ru, lb, ub, opts);
        %     case 'csdp'
        %         % https://projects.coin-or.org/Csdp/
        %         % not recommended for solving LPs
        %         [f, A, b] = setupOPTIproblem(c, A, b, osense, csense, 'csdp');
        %         % solve problem using csdp
        %         [x, obj, exitflag, info] = opti_csdp(f, A, b, lb, ub, [], [], opts);
        %     case 'dsdp'
        %         % http://www.mcs.anl.gov/hs/software/DSDP/
        %         % not recommended for solving large LPs
        %         [f, A, b] = setupOPTIproblem(c, A, b, osense, csense, 'dsdp');
        %         % solve problem using dsdp
        %         [x, obj, exitflag, info] = opti_dsdp(f, A, b, lb, ub, [], [], opts);
        %     case 'ooqp'
        %         % http://pages.cs.wisc.edu/~swright/ooqp/
        %         % not recommended for solving large LPs
        %         [f, Aineq, rl, ru, Aeq, beq] = ...
        %         setupOPTIproblem(c, A, b, osense, csense, 'ooqp');
        %         % solve problem using ooqp
        %         [x, obj, exitflag, info] = ...
        %         opti_ooqp([], f, Aineq, rl, ru, Aeq, beq, lb, ub, opts);
        %     case 'scip'
        %         % http://scip.zib.de/
        %         % http://scip.zib.de/scip.shtml
        %         [f, A, rl, ru, xtype] = ...
        %         setupOPTIproblem(c, A, b, osense, csense, 'scip');
        %         [x, obj, exitflag, info] = ...
        %         opti_scip([], f, A, rl, ru, lb, ub, xtype, [], [], opts);
        %     otherwise
        %         % construct opti object and solve using an automatically
        %         % chosen solver
        %         [f, A, b, e] = setupOPTIproblem(c, A, b, osense, csense, 'auto');
        %         optiobj = opti('f', f, 'mix', A, b, e, 'bounds', lb, ub, ...
        %                     'sense', osense, 'options', opts);
        %         [x, obj, exitflag, info] = solve(optiobj);
        %         auto = 1;
        % end
        % % parse results for solution output structure
        % if ~auto
        %     f = obj * osense;
        % else
        %     f = obj;
        % end
        % [w, y, method, stat, origStat, t] = parseOPTIresult(exitflag, info);

    case 'dqqMinos'
        solutionType = 'basic';
        if ~isunix
            error('dqqMinos can only be used on UNIX systems (macOS or Linux).')
        end

        % save the original directory
        originalDirectory = pwd;

        % set the temporary path to the DQQ solver
        tmpPath = [CBTDIR filesep 'binary' filesep computer('arch') filesep 'bin' filesep 'quadPrecision' filesep 'doubleQuadQuadFBA'];
        cd(tmpPath);

        % create the
        if ~exist([tmpPath filesep 'MPS'], 'dir')
            mkdir([tmpPath filesep 'MPS'])
        end

        % set the name of the MPS file
        if isfield(solverParams, 'MPSfilename')
            MPSfilename = solverParams.MPSfilename;
        else
            MPSfilename = modelID;
        end

        % write out an .MPS file
        MPSfilename = MPSfilename(1:min(8, length(MPSfilename)));
        if ~exist([tmpPath filesep 'MPS' filesep MPSfilename '.mps'], 'file')
            cd([tmpPath filesep 'MPS']);
            writeLPProblem(LPproblem,'fileName',MPSfilename);
            cd(tmpPath);
        end

        sysCall = ['./run1DQQ ' MPSfilename];
        if 0
            [status, cmdout] = system(sysCall);
        else
            %run the command with LD_LIBRARY_PATH cleared just for that
            %call, this avoids issues caused by conflict between matlab and
            %system library versions
            wrapped = sprintf('env -u LD_LIBRARY_PATH -u LD_PRELOAD %s', sysCall);
            [status,cmdout] = system(wrapped);
        end
        if status ~= 0
            fprintf(['\n', sysCall]);
            disp(cmdout)
            error('Call to dqq failed');
        end

        % read the solution
        solfname = [tmpPath filesep MPSfilename '.sol'];
        sol = readMinosSolution(solfname);
        % The optimization problem solved by MINOS is assumed to be
        %        min   osense*s(iobj)
        %        st    Ax - s = 0    + bounds on x and s,
        % where A has m rows and n columns.  The output structure "sol"
        % contains the following data:
        %
        %        sol.inform          MINOS exit condition
        %        sol.m               Number of rows in A
        %        sol.n               Number of columns in A
        %        sol.osense          osense
        %        sol.objrow          Row of A containing a linear objective
        %        sol.obj             Value of MINOS objective (linear + nonlinear)
        %        sol.numinf          Number of infeasibilities in x and s.
        %        sol.suminf          Sum    of infeasibilities in x and s.
        %        sol.xstate          n vector: state of each variable in x.
        %        sol.sstate          m vector: state of each slack in s.
        %        sol.x               n vector: value of each variable in x.
        %        sol.s               m vector: value of each slack in s.
        %        sol.rc              n vector: reduced gradients for x.
        %        sol.y               m vector: dual variables for Ax - s = 0.

        x = sol.x;

        f = c' * x;

        w = sol.rc;

        %don't take the row corresponding to the objective
        if sol.objrow == 1
            y = sol.y(2:end);
            s = b - sol.s(2:end);
        else
            y = sol.y(1:end-1);
            s = b - sol.s(1:end-1);
        end

        % native-to-canonical status translation is consolidated in mapSolverStatus
        [stat, origStat] = mapSolverStatus(solver, 'LP', sol.inform);

        if ~problemTypeParams.debug % if debugging leave the files in case of an error.
            cleanUp = onCleanup(@() DQQCleanup(tmpPath,originalDirectory));
        end
        % return to original directory
        cd(originalDirectory);

    case 'quadMinos'
        solutionType = 'basic';
        if ~isunix
            error('Minos and quadMinos can only be used on UNIX systems (macOS or Linux).')
        end
        originalDirectory = pwd;

        % input precision
        precision = 'double';  % 'single'

        % set the name of the model
        modelName = 'FBA';

        % define the data directory relative to the minos executable path
        cd(MINOS_PATH)
        cd('..')
        dataDirectory = [pwd filesep 'data' filesep 'FBA'];
        mkdir(dataDirectory);

        % write out flat file as .txt representing LP problem to dataDirectory
        [dataDirectory, fname] = writeMinosProblem(LPproblem, precision, modelName, dataDirectory, problemTypeParams.printLevel);

        % change system to quadFBA directory
        cd('quadFBA');

        if 1
            %seems it is necessary to call single precision first
            % call minos
            sysCall = ['./runfba solveLP ' fname ' lp1'];

            if 0
                [status, cmdout] = system(sysCall);
            else
                %run the command with LD_LIBRARY_PATH cleared just for that
                %call, this avoids issues caused by conflict between matlab and
                %system library versions
                wrapped = sprintf('env -u LD_LIBRARY_PATH -u LD_PRELOAD %s', sysCall);
                [status,cmdout] = system(wrapped);
            end

            if contains(lower(cmdout), 'error')
                disp(sysCall);
                disp(cmdout);
                if contains(cmdout,'libgfortran')
                    disp('quadMinos depends on libgfortran.so.6 so make sure it is accessible on the system path.')
                end
                error('Call to runfba failed.');
            end
        end

        % call qminos
        sysCall = ['./qrunfba qsolveLP ' fname ' lp2'];

        if 0
            [status, cmdout] = system(sysCall);
        else
            %run the command with LD_LIBRARY_PATH cleared just for that
            %call, this avoids issues caused by conflict between matlab and
            %system library versions
            wrapped = sprintf('env -u LD_LIBRARY_PATH -u LD_PRELOAD %s', sysCall);
            [status,cmdout] = system(wrapped);
        end

        if contains(lower(cmdout), 'error')
           disp(sysCall);
           disp(cmdout);
           error('Call to qrunfba failed.');
        end

        % read the solution
        if 1
            sol = readMinosSolution([pwd filesep 'q' fname '.sol']);
        else
            sol = readMinosSolution([pwd filesep 'fort.81']);
        end

        % The optimization problem solved by MINOS is assumed to be
        %        min   osense*s(iobj)
        %        st    Ax - s = 0    + bounds on x and s,
        % where A has m rows and n columns.  The output structure "sol" contains the following data:
        %
        %        sol.inform          MINOS exit condition
        %        sol.m               Number of rows in A
        %        sol.n               Number of columns in A
        %        sol.osense          osense
        %        sol.objrow          Row of A containing a linear objective
        %        sol.obj             Value of MINOS objective (linear + nonlinear)
        %        sol.numinf          Number of infeasibilities in x and s.
        %        sol.suminf          Sum    of infeasibilities in x and s.
        %        sol.xstate          n vector: state of each variable in x.
        %        sol.sstate          m vector: state of each slack in s.
        %        sol.x               n vector: value of each variable in x.
        %        sol.s               m vector: value of each slack in s.
        %        sol.rc              n vector: reduced gradients for x.
        %        sol.y               m vector: dual variables for Ax - s = 0.
        x = sol.x;

        f = c' * x;
        
        w = sol.rc;
        origStat = sol.inform;

        %don't take the row corresponding to the objective
        if sol.objrow == 1
            y = sol.y(2:end);
            s = b - sol.s(2:end);
        else
            y = sol.y(1:end-1);
            s = b - sol.s(1:end-1);
        end
        
        % native-to-canonical status translation is consolidated in mapSolverStatus
        [stat, origStat] = mapSolverStatus(solver, 'LP', sol.inform);

        if ~problemTypeParams.debug % if debugging leave the files in case of an error.
            minosCleanUp(pwd,dataDirectory,modelName);
        end

        % return to original directory
        cd(originalDirectory);

    case 'glpk'
        solutionType = 'basic';
        %% GLPK
        %           msglev (default: 1)
        %                  Level of messages output by solver routines:
        %                   0 - No output.
        %                   1 - Error messages only.
        %                   2 - Normal output.
        %                   3 - Full output (includes informational messages).
        param.msglev = problemTypeParams.printLevel;  % level of verbosity
        param.tolbnd = problemTypeParams.feasTol;  % tolerance
        param.toldj = problemTypeParams.optTol;  % tolerance
        if (isempty(csense))
            clear csense
            csense(1:length(b), 1) = 'S';
        else
            csense(csense == 'L') = 'U';
            csense(csense == 'G') = 'L';
            csense(csense == 'E') = 'S';
            csense = columnVector(csense);
        end
        param = updateStructData(param,solverParams);
        %If the feasibility tolerance is changed by the solverParams
        %struct, this needs to be forwarded to the cobra Params for the
        %final consistency test!
        if isfield(solverParams,'tolbnd')
            problemTypeParams.feasTol = solverParams.tolbnd;
        end
        % glpk needs b to be full, not sparse -Ronan
        b = full(b);
        [x, f, y, w, stat, origStat] = solveGlpk(c, A, b, lb, ub, csense, osense, param);
        y = -y;
        w = -w;
        s = b - A * x; % output the slack variables

    case {'lindo_new', 'lindo_old'}
        error('The lindo interfaces are legacy interfaces and will be no longer maintained.');
        %% LINDO
        % if (strcmp(solver, 'lindo_new'))
        %     % use new API (>= 2.0)
        %     [f, x, y, w, s, origStat] = solveCobraLPLindo(A, b, c, csense, lb, ub, osense, problemTypeParams.primalOnlyFlag, false);
        %     % note that status handling may change (see Lindo.h)
        %     if (origStat == 1 || origStat == 2)
        %         stat = 1;  % optimal solution found
        %     elseif(origStat == 4)
        %         stat = 2;  % unbounded
        %     elseif(origStat == 3 || origStat == 6)
        %         stat = 0;  % infeasible
        %     else
        %         stat = -1;  % Solution not optimal or solver problem
        %     end
        % else
        %     % use old API
        %     [f, x, y, w, s, origStat] = solveCobraLPLindo(A, b, c, csense, lb, ub, osense, problemTypeParams.primalOnlyFlag, true);
        %     % Note that status handling may change (see Lindo.h)
        %     if (origStat == 2 || origStat == 3)
        %         stat = 1;  % optimal solution found
        %     elseif(origStat == 5)
        %         stat = 2;  % unbounded
        %     elseif(origStat == 4 || origStat == 6)
        %         stat = 0;  % infeasible
        %     else
        %         stat = -1;  % solution not optimal or solver problem
        %     end
        % end
        %[f,x,y,s,w,stat] = LMSolveLPNew(A,b,c,csense,lb,ub,osense,0);

    case 'lp_solve'
        solutionType = 'basic';
        % lp_solve
        if (isempty(csense))
            [f, x, y, origStat] = lp_solve(c * (-osense), A, b, zeros(size(A, 1), 1), lb, ub);
            f = f * (-osense);
        else
            e(csense == 'E') = 0;
            e(csense == 'G') = 1;
            e(csense == 'L') = -1;
            [f, x, y, origStat] = lp_solve(c * (-osense), A, b, e, lb, ub);
            f = f * (-osense);
        end

        % native-to-canonical status translation is consolidated in mapSolverStatus
        stat = mapSolverStatus('lp_solve', 'LP', origStat);
        s = [];
        w = [];
    case 'mosek'
        % mosek
        param = mergeCobraParams(solverParams,problemTypeParams);
        [cmd,mosekParam] = setMosekParam(param);
        if basicSolution
            mosekParam.MSK_IPAR_INTPNT_BASIS = 'MSK_BI_ALWAYS';
        end
     
        % basis reuse - TODO
        % http://docs.mosek.com/7.0/toolbox/A_guided_tour.html#section-node-_A%20guided%20tour_Advanced%20start%20%28hot-start%29

        % Syntax:      [res] = msklpopt(c,a,blc,buc,blx,bux,solverParams,cmd)
        %
        % Purpose:     Solves the optimization problem
        %
        %                min c'*x
        %                st. blc <= a*x <= buc
        %                    bux <= x   <= bux
        %
        % Description: Required arguments.
        %                c      Is a vector.
        %                a      Is a (preferably sparse) matrix.
        %
        %              Optional arguments.
        %                blc    Lower bounds on constraints.
        %                buc    Upper bounds on constraints.
        %                blx    Lower bounds on variables.
        %                bux    Upper bounds on variables.
        %                solverParams  New MOSEK parameters.
        %                cmd    MOSEK commands.
        %
        %              blc=[] and buc=[] means that the
        %              lower and upper bounds are plus and minus infinite
        %              respectively. The same interpretation is used for
        %              blx and bux. Note -inf is allowed in blc and blx.
        %              Similarly, inf is allowed in buc and bux.


        blc = b;
        buc = b;
        buc(csense == 'G') = inf;
        blc(csense == 'L') = -inf;
        
        prob.c = osense * c;
        prob.a = A;
        prob.blc     = blc;
        prob.buc     = buc;
        prob.blx     = lb;
        prob.bux     = ub;

        if ~isempty(basis)
            prob.sol.bas.skc  = basis.skc;
            prob.sol.bas.skx  = basis.skx;
            prob.sol.bas.xc   = basis.xc;
            prob.sol.bas.xx   = basis.xx;
        end

        if isfield(param,'saveProb') && param.saveProb
            formattedTime = datestr(now, 'yyyymmddHHMMSS');
            LP.cmd=cmd;
            LP.prob=prob;
            LP.param=mosekParam;
            save([formattedTime '_LP_probBeforeMosekopt'],"LP");
        end

        if isfield(param,'debug') && param.debug==1
            prob.names = names;
        end

        if isfield(param,'defaultSolverParam') && param.defaultSolverParam
            [rcode,res] = mosekopt(cmd,prob);
        else
            [rcode,res] = mosekopt(cmd,prob,mosekParam);
        end
        if isfield(param,'lpmethod')
            lpmethod = param.lpmethod;
        else
            lpmethod = 'FREE';
        end

        if rcode~=0
            % MSK_RES_TRM_STALL
            % https://docs.mosek.com/latest/toolbox/response-codes.html#mosek.rescode.trm_stall
            suffix = res.rcodestr;
            suffix = lower(replace(suffix,'MSK_RES_',''));
            url  = 'https://docs.mosek.com/latest/toolbox/response-codes.html';
            url2 = ['https://docs.mosek.com/latest/toolbox/response-codes.html#mosek.rescode.' suffix];
            fprintf('Mosek returned an error or warning, open the following link in your browser:\n');
            %fprintf('<a href="%s">%s</a>\n', url, url);
            fprintf('<a href="%s">%s</a>\n', url2, url2);
        end
            
        %parse mosek result structure
        [stat,origStat,x,y,yl,yu,z,zl,zu,k,basis,pobjval,dobjval,accessedSolution] = parseMskResult(res, basicSolution);
        switch accessedSolution
            case 'bas'
                solutionType = 'basic';
            case 'itr'
                solutionType = 'interior';
        end
                
        if stat ==1 || stat ==3
            f = c'*x;
            %slacks
            sbl = prob.a*x - prob.blc;
            sbu = prob.buc - prob.a*x;
            s = sbu - sbl; %TODO -double check this
            w = zl - zu;
            if problemTypeParams.printLevel>1
                fprintf('%8.2g %s\n',min(sbl), ' min(sbl) = min(A*x - bl), (should be positive)');
                fprintf('%8.2g %s\n',min(sbu), ' min(sbu) = min(bu - A*x), (should be positive)');
            end
        else
            f = NaN;
            s = NaN*ones(size(A,1),1);
        end
        
    case 'mosek_linprog'
        %% mosek
        % if mosek is installed, and the paths are added ahead of matlab's
        % built in paths, then mosek linprog shaddows matlab linprog and
        % is used preferentially

        options=solverParams;
        % only set print level if not set already
        if ~isfield(options,'Display')
            switch problemTypeParams.printLevel
                case 0
                    options.Display='off';
                case 1
                    options.Display='final';
                case 2
                    options.Display='iter';
                otherwise
                    options.Display='off';
            end
        end
        % generate proper mosek options structure for linprog
        options = mskoptimset(options);

        if (isempty(csense))
            [x,f,origStat,output,lambda] = linprog(c*osense,[],[],A,b,lb,ub,[],options);
        else
            Aeq = A(csense == 'E',:);
            beq = b(csense == 'E');
            Ag = A(csense == 'G',:);
            bg = b(csense == 'G');
            Al = A(csense == 'L',:);
            bl = b(csense == 'L');
            clear A;
            A = [Al;-Ag];
            clear b;
            b = [bl;-bg];
            [x,f,origStat,output,lambda] = linprog(c*osense,A,b,Aeq,beq,lb,ub,[],options);
        end
        y = [];
        % native-to-canonical status translation is consolidated in mapSolverStatus
        stat = mapSolverStatus('mosek_linprog', 'LP', origStat);
        if stat == 1
            f = f*osense;
            y = zeros(size(A,1),1);
            y(csense == 'E',1) = -lambda.eqlin;
            y(csense == 'L' | csense == 'G',1) = -lambda.ineqlin;
            y(csense == 'G',1)=-y(csense == 'G',1); %change sign
            w = lambda.lower-lambda.upper;
        end

    case 'gurobi'
        % Free academic licenses for the Gurobi solver can be obtained from
        % http://www.gurobi.com/html/academic.html
        param = mergeCobraParams(solverParams,problemTypeParams);
        gurobiParam = setGurobiParam(param);
        if basicSolution && isfield(gurobiParam, 'Crossover') && gurobiParam.Crossover == 0
            gurobiParam.Crossover = -1;   % automatic: crossover after barrier
        end

        gurobiLP.sense(1:length(b),1) = '=';
        gurobiLP.sense(csense == 'L') = '<';
        gurobiLP.sense(csense == 'G') = '>';

        %modelsense (optional)
        %The optimization sense. Allowed values are 'min' (minimize) or 'max' (maximize). When absent, the default optimization sense is minimization.
        if osense == -1
            gurobiLP.modelsense = 'max';
        else
            gurobiLP.modelsense = 'min';
        end

        gurobiLP.A = A;
        if 1
            gurobiLP.rhs = full(b);
            gurobiLP.lb = full(lb);
            gurobiLP.ub = full(ub);
        else
            gurobiLP.rhs = b;
            gurobiLP.lb = lb;
            gurobiLP.ub = ub;
        end
        %gurobi wants a dense double vector as an objective
        gurobiLP.obj = double(c)+0;%full

        % basis reuse - Ronan
        if ~isempty(basis)
            gurobiLP.cbasis = full(basis.cbasis);
            gurobiLP.vbasis = full(basis.vbasis);
        end

        % call the solver
        resultgurobi = gurobi(gurobiLP,gurobiParam);

        % see the solvers original status -Ronan
        origStat = resultgurobi.status;
        if strcmp(resultgurobi.status, 'INF_OR_UNBD')
            % Dynamic re-solve disambiguation stays in the dispatcher (control
            % flow, not a table lookup): remove the objective and solve again.
            % If the status becomes 'OPTIMAL', it is unbounded, otherwise infeasible.
            % Disable dual reductions for the probe so gurobi returns a definitive
            % status: with presolve dual reductions on, the feasibility probe can
            % itself come back INF_OR_UNBD on some gurobi versions, leaving the
            % original problem mis-classified (seen on the CI gurobi, not locally).
            gurobiLP.obj(:) = 0;
            gurobiParam.DualReductions = 0;
            resultgurobi = gurobi(gurobiLP,gurobiParam);
            if strcmp(resultgurobi.status,'OPTIMAL')
                stat = 2;
            else
                stat = 0; % Gurobi reports infeasible *or* unbounded
            end
        else
            % native-to-canonical status translation is consolidated in mapSolverStatus
            stat = mapSolverStatus('gurobi', 'LP', resultgurobi.status);
            if stat == 1
                if isempty(resultgurobi.x)
                    gurobiLP
                    error('solveCobraLP: gurobi reporting OPTIMAL but no solution')
                end
                [x,f,y,w,s] = deal(resultgurobi.x,resultgurobi.objval,osense*resultgurobi.pi,osense*resultgurobi.rc,resultgurobi.slack);

                if problemTypeParams.printLevel>2
                    res1 = A*x + s - b;
                    disp(norm(res1,inf))
                    res2 = osense*c  - A' * y - w;
                    disp(norm(res2,inf))
                    disp('Check osense*c - A''*lam - w = 0 (stationarity):');
                    res22 = gurobiLP.obj - gurobiLP.A'*resultgurobi.pi - resultgurobi.rc;
                    disp(res22)
                    if ~all(res22<1e-8)
                        pause(0.1);
                    end

                    pause(0.1)
                end

                % save the basis (only available if crossover was used or simplex method)
                % Clear stale input basis to avoid presenting input basis as output basis
                basis = struct();
                if isfield(resultgurobi, 'vbasis')
                    basis.vbasis = resultgurobi.vbasis;
                end
                if isfield(resultgurobi, 'cbasis')
                    basis.cbasis = resultgurobi.cbasis;
                end
            end
        end

        % solution type: a basis is returned only by simplex or by barrier with crossover
        if exist('resultgurobi', 'var') && isfield(resultgurobi, 'vbasis') && ~isempty(resultgurobi.vbasis)
            solutionType = 'basic';
        elseif stat == 1 && isfield(gurobiParam, 'Method') && gurobiParam.Method == 2 ...
                && isfield(gurobiParam, 'Crossover') && gurobiParam.Crossover == 0
            solutionType = 'interior';
        end

        % method requested, with Gurobi's numbering
        % https://docs.gurobi.com/projects/optimizer/en/current/reference/parameters.html#method
        if isfield(gurobiParam, 'Method')
            gurobiMethod = gurobiParam.Method;
        else
            gurobiMethod = -1;
        end
        switch gurobiMethod
            case -1
                lpmethod = 'automatic';
            case 0
                lpmethod = 'primal simplex';
            case 1
                lpmethod = 'dual simplex';
            case 2
                lpmethod = 'barrier';
            case 3
                lpmethod = 'concurrent';
            case 4
                lpmethod = 'deterministic concurrent';
            case 5
                lpmethod = 'deterministic concurrent simplex';
            otherwise
                lpmethod = 'unknown';
        end

    case 'matlab'
        % matlab is not a reliable LP solver
        switch problemTypeParams.printLevel
           case 0
               matlabPrintLevel = 'off';
           case 1
               matlabPrintLevel = 'final';
           case 2
               matlabPrintLevel = 'iter';
           otherwise
               matlabPrintLevel = 'off';
        end

        % Set the solver Options.
        % Seems like matlab tends to ignore the optimalityTolerance (or at
        % least vilates it (e.g. 3*e-6 when tol is set to 1e-6, so we will
        % make this tolerance smaller...)
        if verLessThan('matlab','9.0')
            optToleranceParam = 'TolFun';
            constTolParam = 'TolCon';
        else
            optToleranceParam = 'OptimalityTolerance';
            constTolParam = 'ConstraintTolerance';
        end

        % define clinprog depending on the version of MATLAB
        if verLessThan('matlab','9.1')
            clinprog = @(f,A,b,Aeq,beq,lb,ub,options) linprog(f,A,b,Aeq,beq,lb,ub,[],options);
        else
            clinprog = @(f,A,b,Aeq,beq,lb,ub,options) linprog(f,A,b,Aeq,beq,lb,ub,options);
        end

        if problemTypeParams.optTol < 1e-8
            problemTypeParams.optTol = problemTypeParams.optTol * 100; %make sure, that we are within the range of allowed values.
        end

        linprogOptions = optimoptions('linprog','Display',matlabPrintLevel,optToleranceParam,problemTypeParams.optTol*0.01,constTolParam,problemTypeParams.feasTol);
        % replace all options if they are provided by the solverParameters struct
        linprogOptions = updateStructData(linprogOptions,solverParams);
        %UPdate Tolerance according to actual tolerance used.
        problemTypeParams.feasTol = linprogOptions.(constTolParam);

        if (isempty(csense))
            [x,f,origStat,output,lambda] = clinprog(c*osense,[],[],A,b,lb,ub,linprogOptions);
        else
            Aeq = A(csense == 'E',:);
            beq = b(csense == 'E');
            Ag = A(csense == 'G',:);
            bg = b(csense == 'G');
            Al = A(csense == 'L',:);
            bl = b(csense == 'L');
            Aineq = [Al;-Ag];
            bineq = [bl;-bg];
            [x,f,origStat,output,lambda] = clinprog(c*osense,Aineq,bineq,Aeq,beq,lb,ub,linprogOptions);
        end
        y = [];
        
        % native-to-canonical status translation is consolidated in mapSolverStatus
        stat = mapSolverStatus('matlab', 'LP', origStat);
        if stat == 1
            f = f*osense;
            y = zeros(size(A,1),1);
            y(csense == 'E') = -lambda.eqlin;
            if isfield(lambda,'ineqlin')
                y(csense == 'L' | csense == 'G',1) = lambda.ineqlin;
                y(csense == 'G',1) = - y(csense == 'G',1); %change sign
            end
            w = lambda.lower - lambda.upper;
            s = b - A*x;
        elseif stat == 3
            % Maybe some partial success
            try
                f = f*osense;
                y = zeros(size(A,1),1);
                y(csense == 'E') = -lambda.eqlin;
                if isfield(lambda,'ineqlin')
                    y(csense == 'L' | csense == 'G',1) = lambda.ineqlin;
                    y(csense == 'G',1) = - y(csense == 'G',1); %change sign
                end
                w = osense*(lambda.upper-lambda.lower);
                s = b - A*x;
            catch ME
                % if values cant be assigned, we report a fail.
                stat = 0;
            end
        end

    case {'optSolver_gurobi', 'optSolver_mosek'}
        % optSolver through the optsolver_solve MEX gateway (built only for RunMat)
        optSolverResult = solveOptSolverProblem('LP', A, b, c, [], lb, ub, csense, osense, solver, ...
            problemTypeParams, solverParams);
        [x, f, y, w] = deal(optSolverResult.x, optSolverResult.f, optSolverResult.y, optSolverResult.w);
        stat = optSolverResult.stat;
        origStat = optSolverResult.origStat;
        origStatText = optSolverResult.origStatText;

    case 'optarrow'
        optarrowResult = solveCobraLPOptArrow(LPproblem, problemTypeParams, solverParams);
        x = optarrowResult.x;
        f = optarrowResult.f;
        w = optarrowResult.w;
        y = optarrowResult.y;
        stat = optarrowResult.stat;
        origStat = optarrowResult.origStat;
        origStatText = optarrowResult.origStatText;
        lpmethod = optarrowResult.lpmethod;
        basis = optarrowResult.basis;
        
    case 'tomlab_cplex'
        %% Tomlab
        if (~isempty(csense))
            b_L(csense == 'E') = b(csense == 'E');
            b_U(csense == 'E') = b(csense == 'E');
            b_L(csense == 'G') = b(csense == 'G');
            b_U(csense == 'G') = Inf;
            b_L(csense == 'L') = -Inf;
            b_U(csense == 'L') = b(csense == 'L');
        else
            b_L = b;
            b_U = b;
        end
        tomlabProblem = lpAssign(osense*c,A,b_L,b_U,lb,ub);
        % Result = tomRun('cplex', tomlabProblem, 0);
        % This is faster than using tomRun

        % set parameters
        tomlabProblem.optParam = optParamDef('cplex',tomlabProblem.probType);
        tomlabProblem.QP.F = [];
        tomlabProblem.PriLevOpt = problemTypeParams.printLevel;

        if ~isempty(basis) && ...
                ~ismember('basis',fieldnames(solverParams))
            tomlabProblem.MIP.basis = basis;
        end

        % set tolerance
        tomlabProblem.MIP.cpxControl.EPRHS = problemTypeParams.feasTol;
        tomlabProblem.MIP.cpxControl.EPOPT = problemTypeParams.optTol;

        %Update the parameter struct according to provided parameters
        %This may overwrite feasTol and optTol if provided
        tomlabProblem.MIP.cpxControl = updateStructData(tomlabProblem.MIP.cpxControl,solverParams);

        %UPdate Tolerance according to actual tolerance used.
        problemTypeParams.feasTol = tomlabProblem.MIP.cpxControl.EPRHS;
        problemTypeParams.optTol = tomlabProblem.MIP.cpxControl.EPOPT;

        % solve
        Result = cplexTL(tomlabProblem);

        % Assign results
        x = Result.x_k;
        w = Result.v_k(1:length(lb));
        y = Result.v_k((length(lb)+1):end);
        f = osense*sum(tomlabProblem.QP.c.*Result.x_k);
        s = b - A * x; % output the slack variables
        
        basis = Result.MIP.basis;
        
        origStat = Result.Inform;
%       1 (S,B) Optimal solution found
%       2 (S,B) Model has an unbounded ray
%       3 (S,B) Model has been proved infeasible
%       4 (S,B) Model has been proved either infeasible or unbounded
%       5 (S,B) Optimal solution is available, but with infeasibilities after unscaling
%       6 (S,B) Solution is available, but not proved optimal, due to numeric difficulties
        
        % native-to-canonical status translation is consolidated in mapSolverStatus
        stat = mapSolverStatus('tomlab_cplex', 'LP', origStat);

        % cplexStatus analyzes the CPLEX output Inform code and returns
        % the CPLEX solution status message in ExitText and the TOMLAB exit flag
        % in ExitFlag
        [origStatText, ~] = cplexStatus(origStat);
        
    case 'cplex_direct'
        % used with the current script, only some of the control affoarded with
        % this interface is provided. Primarily, this is to change the print
        % level and whether to minimise the Euclidean Norm of the internal
        % fluxes or not.
        % See solveCobraLPCPLEX.m for more refined control of cplex
        % Ronan Fleming 11/12/2008
        if isfield(LPproblem,'basis') && ~isempty(LPproblem.basis)
            LPproblem.LPBasis = LPproblem.basis;
        end
%         if ~exist('minNorm','var')
%             minNorm=0;
%         end
        [solution,LPprob] = solveCobraLPCPLEX(LPproblem,problemTypeParams.printLevel,1,[],[],minNorm);
        solution.basis = LPprob.LPBasis;
        solution.solver = solver;
        solution.lpmethod = lpmethod; % dummy
     %   solution.slack = [];
        if exist([pwd filesep 'clone1.log'],'file')
            delete('clone1.log')
        end
    case 'cplexlp'
        %https://www.ibm.com/support/knowledgecenter/SSSA5P_12.9.0/ilog.odms.cplex.help/refmatlabcplex/html/cplexlp-m.html
        
%         Inpuy:
%         problem 	Structure containing the following fields
%         f         Double column vector for linear objective function
%         Aineq 	Double matrix for linear inequality constraints
%         bineq 	Double column vector for linear inequality constraints
%         Aeq       Double matrix for linear equality constraints
%         beq       Double column vector for linear equality constraints
%         lb        Double column vector of lower bounds
%         ub        Double column vector of upper bounds
%         x0        Double column vector of initial point of x
%         options 	Options structure created with cplexoptimset

%         Output:
%         x             Solution found by the optimization function. If exitflag > 0, then x is a solution; otherwise, x is the value of the optimization routine when it terminated prematurely.
%         fval          Value of the objective function at the solution x
%         exitflag 	    Integer identifying the reason the optimization method terminated
%         output 	    Structure containing information about the optimization. The fields of the structure are:
%           iterations:   Number of iterations
%           method:    Optimization method used
%           message:      Exit message
%           time:         Execution time of the method
%           cplexstatus:  Status code of the solution
%           cplexstatusstring: Status string of the solution
%         lambda 	    Structure containing the Lagrange multipliers at the solution x (separated by constraint type). This is only available for problems that do not contain quadratic constraints. See cplexqp() for details.

%         try
%             CplexLPproblem = Cplex('fba');
%         catch ME
%             error('CPLEX not installed or licence server not up')
%         end
        
        %https://www.ibm.com/support/knowledgecenter/SSSA5P_12.10.0/ilog.odms.cplex.help/refmatlabcplex/html/cplexoptimset-m.html
        % options = cplexoptimset ('cplex') creates a structure options, which
        % contains all of the CPLEX parameters. 
        options = cplexoptimset('cplex');

        % set the printLevel to the cobra Parameters (dont use .Cur)
        options.output.writelevel = problemTypeParams.printLevel;
        options.barrier.display = problemTypeParams.printLevel;
        options.simplex.display = problemTypeParams.printLevel;
        options.sifting.display = problemTypeParams.printLevel;
        options.paramdisplay = problemTypeParams.printLevel~=0;
        options.output.clonelog = problemTypeParams.printLevel-1;
        if basicSolution && options.barrier.crossover == -1
            options.barrier.crossover = 0;   % automatic crossover after barrier
        end

        if ~isempty(csense)
            boolE=csense == 'E';
            boolL=csense == 'L';
            boolG=csense == 'G';
            %Aineq = [A(boolL,:); - A(boolG,:)];
            %bineq = [b(boolL,:); - b(boolG,:)];
            %        min      c*x
            %        st.      Aineq*x <= bineq
            %                 Aeq*x    = beq
            %                 lb <= x <= ub
            %[x,~,~,output,lambda] = cplexlp(osense*c,Aineq,bineq,A(csense == 'E',:),b(csense == 'E',1),lb,ub,[],options);
            [x,~,~,output,lambda] = cplexlp(osense*c,[A(boolL,:); - A(boolG,:)],[b(boolL,:); - b(boolG,:)],A(boolE,:),b(boolE,1),lb,ub,[],options);
        else
            Aineq=[];
            bineq=[];
            [x,~,~,output,lambda] = cplexlp(osense*c,Aineq,bineq,A,b,lb,ub,[],options);

        end
        
        %check the satus of the solution
        %Note that we are using the original cplex output satus, not the
        %simplified one invented by ibm
        origStat = output.cplexstatus;

%       1 (S,B) Optimal solution found
%       2 (S,B) Model has an unbounded ray
%       3 (S,B) Model has been proved infeasible
%       4 (S,B) Model has been proved either infeasible or unbounded
%       5 (S,B) Optimal solution is available, but with infeasibilities after unscaling
%       6 (S,B) Solution is available, but not proved optimal, due to numeric difficulties
        % native-to-canonical status translation is consolidated in mapSolverStatus
        stat = mapSolverStatus('cplexlp', 'LP', origStat);

        if stat==1 || stat==3
            if all(boolE)
                %this is the dual to the equality constraints
                y = -lambda.eqlin;
            else
                %this is the dual to the equality constraints
                y = sparse(size(A,1),1);
                y(boolE) = -lambda.eqlin;
                y(boolL | boolG,1) = -lambda.ineqlin;
                y(boolG,1) = - y(boolG,1); %change sign
            end
            %objective
            f = c'*x;
            % output the slack variables
            s = b - A * x;
            
            %this is the dual to the simple ineequality constraints : reduced costs
            w =  lambda.lower - lambda.upper;
            
            lpmethod = output.method;
            if 0 %debug
                disp(method)
                norm(osense * c  - A' * y - w,inf)
            end
        else
            x=[];
            y=[];
            s=[];
            w=[];
            f=[];
        end

        % cplexStatus analyzes the CPLEX output Inform code and returns
        % the CPLEX solution status message in ExitText and the TOMLAB exit flag
        % in ExitFlag
        [origStatText, ~] = cplexStatus(origStat);
    case 'ibm_cplex'
        % By default use the complex ILOG-CPLEX interface as it seems to be faster
        % iBM(R) ILOG(R) CPLEX(R) Interactive Optimizer 12.5.1.0

        % Initialize the CPLEX object
        %ILOGcplex = buildCplexProblemFromCOBRAStruct(LPproblem);
        [CplexLPproblem, logFile, logToFile] = setCplexParametersForProblem(CplexLPproblem,problemTypeParams,solverParams,'LP');
        if basicSolution && CplexLPproblem.Param.barrier.crossover.Cur == -1
            CplexLPproblem.Param.barrier.crossover.Cur = 0;   % automatic crossover after barrier
        end
        %logToFile=0;
        

        % optimize the problem
        CplexLPproblem.solve();
    
        if logToFile
            % Close the output file
            fclose(logFile);
        end
                
        % http://www-eio.upc.edu/lceio/manuals/cplex-11/html/overviewcplex/statuscodes.html
        % https://www.ibm.com/support/knowledgecenter/SSSA5P_12.5.1/ilog.odms.cplex.help/refmatlabcplex/html/classCplex.html#a93e3891009533aaefce016703acb30d4
        origStat   = CplexLPproblem.Solution.status;
        %stat = origStat;
        % native-to-canonical status translation is consolidated in mapSolverStatus
        % (code 4 = INF_OR_UNBD is disambiguated by the re-solve below, which
        % stays in the dispatcher; code 1 without a dual field falls through to
        % the -1 catch-all).
        if origStat==1 && isfield(CplexLPproblem.Solution,'dual')
            stat = mapSolverStatus('ibm_cplex', 'LP', origStat);
            if ~isfield(CplexLPproblem.Solution,'x')
                disp(CplexLPproblem)
            end
            x = CplexLPproblem.Solution.x;
            if 1
                f = c'*x;
                w = CplexLPproblem.Solution.reducedcost;
                y = CplexLPproblem.Solution.dual;
            else
                f = CplexLPproblem.Solution.objval; %do not use as it gives the opposite sign for maximise
                w = osense*CplexLPproblem.Solution.reducedcost;
                y = osense*CplexLPproblem.Solution.dual;
            end

            %res1 = A*solution.full + solution.slack - b;
            s = b - A * x; % output the slack variables
            
            %save basis also
            basis = CplexLPproblem.Start;
            
        elseif origStat == 2 ||   origStat == 20
            stat = mapSolverStatus('ibm_cplex', 'LP', origStat); %unbounded
        elseif origStat == 3
            stat = mapSolverStatus('ibm_cplex', 'LP', origStat); %infeasible
        elseif origStat == 4
            % this is likely unbounded, but could be infeasible
            % lets check, by solving an additional LP with no objective.
            % if that LP has a solution, it's unbounded. If it doesn't, it's infeasible.
            Solution = CplexLPproblem.Solution;
            CplexLPproblem.Model.obj(:) = 0;
            CplexLPproblem.solve();
            origStatNew   = CplexLPproblem.Solution.status;
            if origStatNew == 1
                stat = 2;
            else
                stat = 0;
            end
            % restore the original solution.
            % restore the original solution.
            CplexLPproblem.Solution = Solution;
        elseif origStat == 5 || origStat == 6
            stat = mapSolverStatus('ibm_cplex', 'LP', origStat);% Almost optimal solution
            f = CplexLPproblem.Solution.objval;
            x = CplexLPproblem.Solution.x;
            w = osense*CplexLPproblem.Solution.reducedcost;
            y = osense*CplexLPproblem.Solution.dual;
            s = b - A * x; % output the slack variables
        elseif (origStat >= 10 && origStat <= 12) || origStat == 21 || origStat == 22
            % abort due to reached limit. check if there is a solution and return it.
            stat = mapSolverStatus('ibm_cplex', 'LP', origStat);
            if isfield(CplexLPproblem.Solution ,'x')
                x = CplexLPproblem.Solution.x;
            else
               % no solution returned
                stat = -1;
            end
            if isfield(CplexLPproblem.Solution ,'reducedcost')
                w = osense*CplexLPproblem.Solution.reducedcost;
            end
            if isfield(CplexLPproblem.Solution ,'dual')
                y = osense*CplexLPproblem.Solution.dual;
            end
        elseif origStat==101
            warning('101')
            % Bug B fix: assign a defined canonical status (previously stat was
            % left at its default 0, wrongly reporting infeasible).
            stat = mapSolverStatus('ibm_cplex', 'LP', origStat);
        else
            stat = -1;
        end
        if 0
            % cplexStatus analyzes the CPLEX output Inform code and returns
            % the CPLEX solution status message in ExitText and the TOMLAB exit flag
            % in ExitFlag
            [origStatText, ~] = cplexStatus(origStat);
        else
            origStat = CplexLPproblem.Solution.statusstring;
        end

        switch CplexLPproblem.Param.lpmethod.Cur
            case 0
                method='AUTOMATIC';
            case 1
                method='PRIMAL';
            case 2
                method='DUAL';
            case 3
                method='NETWORK';
            case 4
                method='BARRIER';
            case 5
                method='SIFTING';
            case 6
                method='CONCURRENT';
        end
        % 1 = (Simplex or Barrier) Optimal solution is available.
        labindex = 1;
        if exist([pwd filesep 'clone1_' labindex '.log'],'file')
            delete([pwd filesep 'clone1_' labindex '.log'])
        end
        if exist([pwd filesep 'clone2_' labindex '.log'],'file')
            delete([pwd filesep 'clone2_' labindex '.log'])
        end
        

    case 'lindo'
        %%
        error('The lindo interface is obsolete.');
    case 'pdco'
        solutionType = 'interior';
        % changed 30th May 2015 with Michael Saunders
        % -----------------------------------------------------------------------
        % pdco.m: Primal-Dual Barrier Method for Convex Objectives (16 Dec 2008)
        % -----------------------------------------------------------------------
        % AUTHOR:
        %    Michael Saunders, Systems Optimization Laboratory (SOL),
        %    Stanford University, Stanford, California, USA.
        %    interfaced with Cobra toolbox by Ronan Fleming, 27 June 2009
        
        % pdco is a general purpose convex optization solver, not only a
        % linear optimization solver. As such, much control over the optimal
        % solution and the method for solution is available. However, this
        % also means you may have to tune the various parameters here,
        % especially xsize and zsize (see pdco.m) to get the real optimal
        % objective value

        [nMet,nRxn]=size(A);

        %pdco only works with equality constraints and box constraints so
        %any other linear constraints need to be reformulated in terms of
        %slack variables
        %indl = find(csense == 'L'); %  A*x + s =   b
        %indg = find(csense == 'G'); % -A*x + s = - b
        
        if ~any(csense == 'L' | csense == 'G')
            Aeq  =  A;
            beq  =  b;
            lbeq = lb;
            ubeq = ub;
            ceq  =  c;
        else
            Aeq = A;
            Aeq(csense == 'G',:) = -1*Aeq(csense == 'G',:);
            beq = b;
            beq(csense == 'G',:) = -1*beq(csense == 'G',:);
            K = speye(nMet);
            K = K(:,csense == 'L' | csense == 'G');
            Aeq = [Aeq K];
            nSlacks = nnz(csense == 'L' | csense == 'G');
            lbeq = [lb ; zeros(nSlacks,1)];
            ubeq = [ub ; inf*ones(nSlacks,1)];
            ceq  = [c  ; zeros(nSlacks,1)];
        end
        
        %parameters to provide to pdco are the following:
        % d1,d2,options,x0,y0,z0,xsize,zsize
        
        % generate set of default parameters for this solver
        options = pdcoSet();
        options.Method = 2;
        
        % set the printLevel
        options.Print=problemTypeParams.printLevel;
        
        % overwrite with problem type parameters
        options.FeaTol = problemTypeParams.feasTol;
        options.OptTol = problemTypeParams.optTol;
        
        % overwrite with solver specific parameters if provided
        options = updateStructData(options,solverParams);
        
        % setting d1 to zero is dangerous numerically, but is necessary to avoid
        % minimising the Euclidean norm of the optimal flux. A more
        % numerically stable way is to use pdco via solveCobraQP, which has
        % a more reasonable d1 and should be more numerically robust. -Ronan
        if isfield(solverParams,'d1')
            d1 = solverParams.d1;
        else
            d1 = 1e-4;
        end
        if isfield(solverParams,'d2')
            d2 = solverParams.d2;
        else
            d2 = 5e-4;
        end
        if isfield(solverParams,'x0')
            x0 = solverParams.x0;
        else
            x0 = ones(size(Aeq,2),1);
        end
        if isfield(solverParams,'y0')
            y0 = solverParams.y0;
        else
            y0 = ones(size(Aeq,1),1);
        end
        if isfield(solverParams,'z0')
            z0 = solverParams.z0;
        else
            z0 = ones(size(Aeq,2),1);
        end
        if isfield(solverParams,'xsize')
            xsize = solverParams.xsize;
        else
            xsize = 1;
        end
        if isfield(solverParams,'zsize')
            zsize = solverParams.zsize;
        else
            zsize = 1;
        end
        
        [x,y,w,inform,~,~,~] = pdco(osense*ceq,Aeq,beq,lbeq,ubeq,d1,d2,options,x0,y0,z0,xsize,zsize);
        
        if 0%1 for debug
            norm(Aeq*x - beq,inf)
            norm(Aeq*x - beq + (d2^2)*y,inf)
        end
        
        % inform = 0 if a solution is found;
        %        = 1 if too many iterations were required;
        %        = 2 if the linesearch failed too often;
        %        = 3 if the step lengths became too small;
        %        = 4 if Cholesky said ADDA was not positive definite.
        % native-to-canonical status translation is consolidated in mapSolverStatus
        stat = mapSolverStatus('pdco', 'LP', inform);
        if stat == 1
            if ~any(csense == 'L' | csense == 'G')
                s = zeros(nMet,1);
            else
                s = zeros(nMet,1);
                s(csense == 'L' | csense == 'G') = x(nRxn+1:end);
                s(csense == 'G') = -s(csense == 'G');
                %switch the sign of the dual to the constraint that was
                %switched
                y(csense == 'G') = -y(csense == 'G');
            end
            x =   x(1:nRxn);
            w =   w(1:nRxn);

            if 0
                norm(A*x + s - b + (d2^2)*y,inf)
                norm(c - A'*y - w,inf)
                norm(osense*c - A'*y - w,inf)
            end
            f = c'*x;
        else
            f = NaN;
        end
        origStat = inform;
          
        %update parameters for testing optimality criterion
        problemTypeParams.feasTol = options.FeaTol;
        problemTypeParams.optTol = options.OptTol;
    case 'mps'
        fprintf(' > The interface to ''mps'' from solveCobraLP is not supported anymore.\n -> Instead use >> writeCbModel(model, ''mps'');\n');
        % temporary legacy support
        writeLPProblem(LPproblem,'fileName','LP.mps','solverParams',solverParams);
        stat = 1;
    otherwise
        if isempty(solver)
            error('There is no solver for LP problems available');
        else
            error(['Unknown solver: ' solver]);
        end

end
if stat == -1
    % this is slow, so only check it if there is a problem
    if any(any(~isfinite(A(A~=0))))
        error('Cannot perform LP on a stoichiometric matrix with NaN of Inf coefficents.')
    end
end

% solver noise as exact zeros (zeroSolutionNoise): only for an optimal primal vector
zeroNoiseReport = struct('applied', false, 'nZeroed', 0, 'nRestored', 0, 'maxEqualityChange', 0, ...
    'maxInequalityIncrease', 0, 'objectiveChange', 0);
if stat == 1 && ~any(strcmp(solver, {'mps', 'cplex_direct'})) && isfield(problemTypeParams, 'zeroNoise') ...
        && ~isempty(problemTypeParams.zeroNoise) && problemTypeParams.zeroNoise && numel(x) == size(A, 2)
    xBeforeZeroNoise = x;
    [x, zeroNoiseReport] = zeroSolutionNoise(struct('A', A, 'b', b, 'csense', csense, 'lb', lb, 'ub', ub, 'c', c), ...
        x, problemTypeParams.feasTol, problemTypeParams.optTol);
    if zeroNoiseReport.nZeroed > 0
        f = f + c' * (x - xBeforeZeroNoise);
        if exist('s', 'var') && numel(s) == size(A, 1)
            s = b - A * x;   % slack of the returned vector
        end
    end
end

if stat==1 && ~strcmp(solver,'mps')
    %TODO: pull out slack variable from every solver interface (see list of solvers below)
    if ~exist('s','var')
        % slack variables required for optimality condition check, if they are
        % not already provided
        s = b - A * x;
        %optimality condition check should still check for satisfaction of the
        %optimality conditions
        s(csense == 'E')=0;
    else
        %optimality condition check should still check for satisfaction of the
        %optimality conditions
        s(csense == 'E')=0;
    end
else
    s = [];
end

if ~strcmp(solver,'cplex_direct') && ~strcmp(solver,'mps')
    % assign solution
    time = etime(clock, t_start);
    if ~exist('basis','var'), basis=[]; end
    [solution.full, solution.obj, solution.rcost, solution.dual, solution.slack, ...
     solution.solver, solution.lpmethod, solution.stat, solution.origStat, ...
     solution.origStatText,solution.time,solution.basis] = deal(x,f,w,y,s,solver,lpmethod,stat,origStat,origStatText,time,basis);
    solution.zeroNoise = zeroNoiseReport;
    solution.solutionType = solutionType;
elseif strcmp(solver,'mps')
    solution = [];
else
    % cplex_direct assigns its own solution structure
    if solution.stat == 1 && isfield(problemTypeParams, 'zeroNoise') && ~isempty(problemTypeParams.zeroNoise) ...
            && problemTypeParams.zeroNoise && numel(solution.full) == size(A, 2)
        xBeforeZeroNoise = solution.full;
        [solution.full, zeroNoiseReport] = zeroSolutionNoise(struct('A', A, 'b', b, 'csense', csense, ...
            'lb', lb, 'ub', ub, 'c', c), solution.full, problemTypeParams.feasTol, problemTypeParams.optTol);
        solution.obj = solution.obj + c' * (solution.full - xBeforeZeroNoise);
    end
    solution.zeroNoise = zeroNoiseReport;
    solution.solutionType = solutionType;
end

% check the optimality conditions for various solvers
 %if ~any(strcmp(solver, {'mps','dqqMinos'}))
 if ~any(strcmp(solver, {'mps'}))
     if solution.stat == 1
         if ~isempty(solution.slack) && ~isempty(solution.full)
             % determine the residual 1
             res1 = A*solution.full + solution.slack - b;
             res1(~isfinite(res1))=0;
             tmp1 = norm(res1, inf);
             
             % evaluate the optimality condition 1
             if tmp1 > problemTypeParams.feasTol * 1e2
                 disp(solution.origStat)
                 warning(['[' solver '] Primal optimality condition in solveCobraLP not satisfied, residual = ' num2str(tmp1) ', while feasTol = ' num2str(problemTypeParams.feasTol)])
                 solution.origStat = [solution.origStat ' WARNING Primal optimality condition in solveCobraLP not satisfied'];
             else
                 if problemTypeParams.printLevel > 0
                     fprintf(['\n > [' solver '] Primal optimality condition in solveCobraLP satisfied.']);
                 end
             end
         end
         
         if ~isempty(solution.rcost) && ~isempty(solution.dual) && ~any(strcmp(solver, {'glpk','matlab'})) 
             
             % determine the residual 2
             res2 = osense * c  - A' * solution.dual - solution.rcost;
             tmp2 = norm(res2, inf); %TODO matlab linprog still does not pass Testing testDifferentLPSolvers using matlab
             
             % evaluate the optimality condition 2
             if tmp2 > problemTypeParams.optTol * 1e2
                 disp(solution.origStat)
                 if ~(length(A)==1 && strcmp(solver,'pdco')) %todo, why does pdco choke on small A?
                    warning(['[' solver '] Dual optimality condition in solveCobraLP not satisfied, residual = ' num2str(tmp2) ', while optTol = ' num2str(problemTypeParams.optTol)])
                 end
                 solution.origStat = [solution.origStat ' WARNING Dual optimality condition in solveCobraLP not satisfied'];
             else
                 if problemTypeParams.printLevel > 0
                     fprintf(['\n > [' solver '] Dual optimality condition in solveCobraLP satisfied.\n']);
                 end
             end
         end
     end
end

end


%%%%%%%%%%%%%%% Private functions %%%%%%%%%%%%%%%%%%%%%%%%%55
%% solveGlpk Solve actual LP problem using glpk and return relevant results
function [x,f,y,w,stat,origStat] = solveGlpk(c,A,b,lb,ub,csense,osense,params)

% old way of calling glpk
%[x,f,stat,extra] = glpkmex(osense,c,A,b,csense,lb,ub,[],params);
[x,f,origStat,extra] = glpk(c,A,b,lb,ub,csense,[],osense,params);
y = extra.lambda;
w = extra.redcosts;
% native-to-canonical status translation is consolidated in mapSolverStatus
stat = mapSolverStatus('glpk', 'LP', origStat);
end





% function [varargout] = setupOPTIproblem(c,A,b,osense,csense,solver)
% % setup the constraint coeffiecient matrix and rhs vector for OPTI solvers
% % this can be done here for lower level calls or disregarded when solver is
% % called using an OPTI object as argument

% % set constraint type
% e = zeros(size(A,1),1);
% e(strcmpi(cellstr(csense),'L')) = -1;
% e(strcmpi(cellstr(csense),'E')) = 0;
% e(strcmpi(cellstr(csense),'G')) = 1;
% Aeq = A(e==0,:);
% Ainl = A(e<0,:);
% Aing = A(e>0,:);
% beq = b(e==0,:);
% binl = b(e<0,:);
% bing = b(e>0,:);
% Aineq = [Ainl;-Aing];
% bineq = [binl;-bing];

% switch solver
%     case 'clp'
%         varargout{1} = full(c*osense);
%         varargout{2} = [Aineq;Aeq];
%         ru = [bineq;beq];
%         rl = -Inf(size(Aineq,1)+size(Aeq,1),1);
%         rl(size(Aineq,1)+1:end) = beq;
%         varargout{3} = rl;
%         varargout{4} = ru;
%     case 'csdp'
%         varargout{1} = full(c*osense);
%         varargout{2} = [Aineq;Aeq;-Aeq];
%         varargout{3} = [bineq;beq;-beq];
%     case 'dsdp'
%         varargout{1} = full(c*osense);
%         varargout{2} = [Aineq;Aeq;-Aeq];
%         varargout{3} = [bineq;beq;-beq];
%     case 'ooqp'
%         varargout{1} = full(c*osense);
%         varargout{2} = Aineq;
%         ru = bineq;
%         rl = -Inf(size(Aineq,1),1);
%         varargout{3} = rl;
%         varargout{4} = ru;
%         varargout{5} = Aeq;
%         varargout{6} = beq;
%     case 'scip'
%         varargout{1} = full(c*osense);
%         varargout{2} = [Aineq;Aeq];
%         ru = [bineq;beq];
%         rl = -Inf(size(Aineq,1)+size(Aeq,1),1);
%         rl(size(Aineq,1)+1:end) = beq;
%         varargout{3} = rl;
%         varargout{4} = ru;
%         varargout{5} = repmat('C',size(c*osense));
%     case 'auto'
%         varargout{1} = full(c);
%         varargout{2} = A;
%         varargout{3} = b;
%         varargout{4} = e;
%     otherwise
%         warning('Unsupported solver specified.\n OPTI will automatically determine problem type and solver');
% end
% if ~issparse(A)
%     varargout{2} = sparse(varargout{2});
% end


% function [w,y,method,stat,exitflag,t] = parseOPTIresult(varargin)
% exitflag = varargin{1};
% info = varargin{2};
% w = [];
% y = [];
% method = [];
% stat = exitflag;
% t = [];
% if isfield(info,'Lambda')
%     if isfield(info.Lambda,'bounds')
%         w = info.Lambda.bounds;
%     end
%     if isfield(info.Lambda,'eqlin') & isfield(info.Lambda,'ineqlin')
%         % need to check whether duals from all constraints are included
%         y = [info.Lambda.ineqlin;info.Lambda.eqlin];
%     end
% end
% if isfield(info,'Algorithm')
%     method = info.Algorithm;
% end
% switch exitflag
%     case -5 % user exit
%         stat = -1;
%     case -4 % unknown exit
%         stat = -1;
%     case -3 % clp error/lack of progress/numerical error
%         stat = -1;
%     case -2 % stuck at edge primal/dual infeasibility
%         stat = 0;
%     case -1 % primal/dual infeasible
%         stat = 0;
%     case 0 % exceeded maximum iterations - no solution
%         stat = -1;
%     case 1 % primal optimal
%         stat = 1;
%     case 3 % partial success - csdp
%         stat = 3;
% end
% if isfield(info,'Time')
%     t = info.Time;
% end

% function opts = setupOPTIoptions(varargin)
% % since most mex files for solvers and OPTI do error handling from within
% % only the basic options compliant with other cobra methods has been setup
% % with with similar exception handling
% % input accepted is either a list of parameters or structure with fields
% % corresponding to opti parameters
% opts = optiset();
% setdisp = 0;
% setwarn = 0;
% % if first argument is structure
% if isstruct(varargin{1})
%     params = varargin{1};
%     if isfield(params,'solver')
%         opts = optiset(opts,'solver',params.solver);
%     else
%         opts = optiset(opts,'solver','auto');
%     end
%     if isfield(params,'printLevel')
%         printLevel = params.printLevel;
%         params = rmfield(params,'printLevel');
%     end
%     if isfield(params,'display')
%         opts = optiset(opts,'display',params.display);
%         setdisp = 1;
%     end
%     if isfield(params,'warnings')
%         opts = optiset(opts,'warnings',params.warnings);
%         setwarn = 1;
%     end
%     if isfield(params,'tolrfun')
%         opts = optiset(opts,'tolrfun',params.tolrfun);
%     end
%     if isfield(params,'tolafun')
%         opts = optiset(opts,'tolafun',params.tolafun);
%     end
%     if isfield(params,'solverOpts')
%         solverOpts = params.solverOpts;
%     else
%         solverOpts = [];
%     end
%     if strcmp(params.solver,'clp') | strcmp(params.solver,'ooqp') |...
%        strcmp(params.solver,'scip') | strcmp(params.solver,'auto')
%         if isfield(params,'method')
%             solverOpts.method = params.method;
%         end
%     else
%         warning('OPTI method cannot be set for LP solvers other than CLP, OOQP and SCIP');
%     end
%     varargin = varargin(2:end);
% end
% % other input arguments are name value pairs
% optname = varargin(1:2:length(varargin));
% optval = varargin(2:2:length(varargin));
% % optlist = {'solver','method','printLevel','display','warnings',...
% %            'tolrfun','tolafun','optTol','solverOpts'};
% if any(strcmpi(optname,'solver'))
%     opts = optiset(opts,'solver',optval{strcmpi(optname,'solver')});
% end
% if any(strcmpi(optname,'printLevel'))
%     printLevel = optval{strcmpi(optname,'printLevel')};
% end
% % override printLevel using display and warning fields in params
% if any(strcmpi(optname,'display'))
%     opts = optiset(opts,'display',optval{strcmpi(optname,'display')});
%     setdisp = 1;
% end
% if any(strcmpi(optname,'warnings'))
%     opts = optiset(opts,'warnings',optval{strcmpi(optname,'warnings')});
%     setwarn = 1;
% end
% if any(strcmpi(optname,'tolrfun'))
%     opts = optiset(opts,'tolrfun',optval{strcmpi(optname,'tolrfun')});
% end
% if any(strcmpi(optname,'tolafun'))
%     opts = optiset(opts,'tolafun',optval{strcmpi(optname,'tolafun')});
% end
% % functionality to be added later
% % if any(strcmpi(optname,'solverOpts'))
% %     if ~exist('solverOpts','var')||(exist('solverOpts','var') && isempty(solverOpts))
% %         solverOpts = optval{strcmpi(optname,'solverOpts')};
% %     else
% %         % overwrite existing solverOpts fields and values
% %         newsolverOpts = optval{strcmpi(optname,'solverOpts')};
% %         newOpts = fieldnames(newsolverOpts);
% %         oldOpts = fieldnames(solverOpts);
% %
% %     end
% % %     opts = optiset(opts,'solverOpts',optval{strcmpi(optname,'solverOpts')});
% % else
% %     solverOpts = [];
% % end
% if any(strcmpi(optname,'method'))
%     solverOpts.method = optval{strcmpi(optname,'method')};
% end
% if any(strcmpi(optname,'optTol'))
%     optTol = optval{strcmpi(optname,'optTol')};
% end
% if exist('solverOpts','var')&&~isempty(solverOpts)
%     opts = optiset(opts,'solverOpts',solverOpts);
% end
% if exist('optTol','var')&& ~isempty(optTol)
%     opts = optiset(opts,'tolrfun',optTol,'tolafun',optTol);
% end
% % printLevel
% if exist('printLevel','var') & ~setdisp & ~setwarn
%     if printLevel == 0
%         disp = 'off';
%         warnings = 'none';
%     elseif printLevel == 1
%         disp = 'off';
%         warnings = 'critical';
%     elseif printLevel == 2
%         disp = 'final';
%         warnings = 'critical';
%     elseif printLevel == 3
%         disp = 'iter';
%         warnings = 'critical';
%     elseif printLevel > 10
%         disp = 'all';
%         warnings = 'all';
%     end
%     opts = optiset(opts,'display',disp,'warnings',warnings);
% end
