function solution = solveCobraMIQP(MIQPproblem, varargin)
% Solves constraint-based QP problems
% The solver defined in the `CBT_MIQP_SOLVER` global variable (set using
% `changeCobraSolver`). Solvers currently available are 'tomlab_cplex'
%
% USAGE:
%
%    solution = solveCobraMIQP(MIQPproblem, varargin)
%
% Solves problems of the type
% :math:`min osense * 0.5 x' * F * x + osense * c' * x`
% s/t. :math:`lb <= x <= ub`
% :math:`A * x  <=/=/>= b`
% `xi` = integer
%
% INPUT:
%    MIQPproblem:     Structure containing the following fields describing the MIQP problem to be solved
%
%                       * .A - LHS matrix
%                       * .b - RHS vector
%                       * .F - F matrix for quadratic objective (see above)
%                       * .c - Objective coeff vector
%                       * .lb - Lower bound vector
%                       * .ub - Upper bound vector
%                       * .osense - Objective sense (-1 max, +1 min)
%                       * .csense - Constraint senses, a string containting the constraint sense for
%                         each row in A ('E', equality, 'G' greater than, 'L' less than).
%                       * .vartype - Variable types ('C' continuous, 'I' integer, 'B' binary)
%
% NOTE:
%    For the `gurobi` solver interface, this function also builds
%    `MIQPproblem.vtype`, `.Q`, `.modelsense`, `.rhs`, `.sense`, and `.obj`
%    (Gurobi-native aliases of `.vartype`, `.F`, `.osense`, `.b`, `.csense`,
%    and `.c`). An internal log filename literal also contains the text
%    `MIQPproblem.log`; this is not a struct field.
%
% Optional parameters can be entered using parameters structure or as
% parameter followed by parameter value: i.e. ,'printLevel', 3)
% Setting `parameters` = 'default' uses default setting set in
% `getCobraSolverParameters`.
%
% OPTIONAL INPUTS:
%    varargin:        Additional parameters either as parameter struct, or as
%                     parameter/value pairs. A combination is possible, if
%                     the parameter struct is either at the beginning or the
%                     end of the optional input.
%                     All fields of the struct which are not COBRA parameters
%                     (see `getCobraSolverParamsOptionsForType`) for this
%                     problem type will be passed on to the solver in a
%                     solver specific manner. Some optional parameters which
%                     can be passed to the function as parameter value pairs,
%                     or as part of the options struct are listed below:
%    printLevel:      Print level for solver
%    saveInput:       Saves LPproblem to filename specified in field.
%
% OUTPUT:
%    solution:        Structure containing the following fields describing a MIQP solution
%
%                       * .full:        Full MIQP solution vector
%                       * .obj:         Objective value
%                       * .solver:      Solver used to solve MIQP problem
%                       * .stat:        Solver status in standardized form (see below)
%
%                         * 1 - Optimal solution found
%                         * 2 - Unbounded solution
%                         * 0 - Infeasible MIQP
%                         * -1 - No optimal solution found (time limit etc)
%                         * 3 - Solution exists but with problems
%                       * .origStat:    Original status returned by the specific solver
%                       * .time:        Solve time in seconds
%
% .. Author:
%       - Markus Herrgard 6/8/07
%       - Tim Harrington 05/18/12 Added support for the Gurobi 5.0 solver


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

[cobraParams,solverParams] = parseSolverParameters('MIQP',varargin{:}); % get the solver parameters

solver = cobraParams.solver;

% Save Input if selected
if ~isempty(cobraParams.saveInput)
    fileName = cobraParams.saveInput;
    if ~find(regexp(fileName, '.mat'))
        fileName = [fileName '.mat'];
    end
    display(['Saving MILPproblem in ' fileName]);
    save(fileName, 'MILPproblem')
end

[A,b,F,c,lb,ub,csense,osense, vartype] = ...
    deal(MIQPproblem.A,MIQPproblem.b,MIQPproblem.F,MIQPproblem.c,MIQPproblem.lb,MIQPproblem.ub,...
    MIQPproblem.csense,MIQPproblem.osense, MIQPproblem.vartype);
[x, f] = deal([]);

t_start = clock;
switch solver
%% CPLEX through TOMLAB
    case 'tomlab_cplex'
        if (~isempty(csense))
            b_L(csense == 'E') = b(csense == 'E');
            b_U(csense == 'E') = b(csense == 'E');
            b_L(csense == 'G') = b(csense == 'G');
            b_U(csense == 'G') = inf;
            b_L(csense == 'L') = -inf;
            b_U(csense == 'L') = b(csense == 'L');
        else
            b_L = b;
            b_U = b;
        end
        intVars = find((vartype == 'B') | (vartype == 'I'));
        % tomlabProblem = qpAssign(osense*F,osense*c,A,b_L,b_U,lb,ub,[],'CobraQP');
        tomlabProblem  = miqpAssign(osense*F, osense*c, A, b_L, b_U, lb, ub,[], ...
                             intVars, [],[],[],'CobraMIQP');
        tomlabProblem.CPLEX.LogFile = 'MIQPproblem.log';

        % optional parameters
        printLvl = cobraParams.printLevel;

        tomlabProblem.MIP.cpxControl.TILIM = cobraParams.timeLimit; % time limit
        tomlabProblem.MIP.cpxControl.THREADS = 1; % by default use only one thread
        % set tolerances
        tomlabProblem.MIP.cpxControl.EPINT = cobraParams.intTol;
        tomlabProblem.MIP.cpxControl.EPGAP = cobraParams.relMipGapTol;
        tomlabProblem.MIP.cpxControl.EPRHS = cobraParams.feasTol;
        tomlabProblem.MIP.cpxControl.EPOPT = cobraParams.optTol;
        tomlabProblem.MIP.cpxControl.EPAGAP = cobraParams.absMipGapTol;

        tomlabProblem.MIP.cpxControl = updateStructData(tomlabProblem.MIP.cpxControl,solverParams);

        Result = tomRun('cplex', tomlabProblem, printLvl);

        x = Result.x_k;
        f = osense*Result.f_k;
        stat = Result.Inform;
        % native-to-canonical status translation is consolidated in mapSolverStatus
        solStat = mapSolverStatus('tomlab_cplex', 'MIQP', stat);
            %%
    case 'gurobi_mex'
        % Free academic licenses for the Gurobi solver can be obtained from
        % http://www.gurobi.com/html/academic.html
        %
        % The code below uses Gurobi Mex to interface with Gurobi. It can be downloaded from
        % http://www.convexoptimization.com/wikimization/index.php/Gurobi_Mex:_A_MATLAB_interface_for_Gurobi

        clear opts            % Use the default parameter settings
        if printLevel == 0
           % Version v1.10 of Gurobi Mex has a minor bug. For complete silence
           % Remove Line 736 of gurobi_mex.c: mexPrintf("\n");
           opts.Display = 0;
           opts.DisplayInterval = 0;
        else
           opts.Display = 1;
        end



        if (isempty(csense))
            clear csense
            csense(1:length(b),1) = '=';
        else
            csense(csense == 'L') = '<';
            csense(csense == 'G') = '>';
            csense(csense == 'E') = '=';
            csense = csense(:);
        end

        % Gurobi passes individual terms instead of an F matrix. qrow and
        % qcol specify which variables are multipled to get each term,
        % while qval specifies the coefficients of each term.

        [qrow,qcol,qval]=find(F);
        qrow=qrow'-1;   % -1 because gurobi numbers indices from zero, not one.
        qcol=qcol'-1;
        qval=0.5*qval';

        opts.QP.qrow = int32(qrow);
        opts.QP.qcol = int32(qcol);
        opts.QP.qval = qval;
        opts.Method = 0;    % 0 - primal, 1 - dual
        opts.Presolve = -1; % -1 - auto, 0 - no, 1 - conserv, 2 - aggressive

        % set parameters
        opts.MIPGap = cobraParams.relMipGapTol;
        if cobraParams.intTol <= 1e-09
            opts.IntFeasTol = 1e-09;
        else
            opts.IntFeasTol = cobraParams.intTol;
        end
        opts.FeasibilityTol = cobraParams.feasTol;
        opts.OptimalityTol = cobraParams.optTol;
        opts = updateStructData(opts,solverParams);

        %gurobi_mex doesn't cast logicals to doubles automatically
    	c = double(c);
        [x,f,origStat,output,y] = gurobi_mex(c,osense,sparse(A),b, ...
                                             csense,lb,ub,vartype,opts);
        % native-to-canonical status translation is consolidated in mapSolverStatus
        solStat = mapSolverStatus('gurobi_mex', 'MIQP', origStat);
        % keep the native code in stat so it is stored as solution.origStat
        stat = origStat;
        
        
    case 'gurobi'
     % Free academic licenses for the Gurobi solver can be obtained from
        % http://www.gurobi.com/html/academic.html
        resultgurobi = struct('x',[],'objval',[],'pi',[]);
        params = struct();
        if cobraParams.printLevel == 0
            params.OutputFlag = 0;
            params.DisplayInterval = 1;
        else
            params.OutputFlag = 1;
            params.DisplayInterval = 5;
        end

        params.Method = 0;    %-1 = automatic, 0 = primal simplex, 1 = dual simplex, 2 = barrier, 3 = concurrent, 4 = deterministic concurrent
        params.Presolve = -1; % -1 - auto, 0 - no, 1 - conserv, 2 - aggressive
        %Set tolerances
        params.MIPGap = cobraParams.relMipGapTol;
        if cobraParams.intTol <= 1e-09
            params.IntFeasTol = 1e-09;
        else
            params.IntFeasTol = cobraParams.intTol;
        end
        params.FeasibilityTol = cobraParams.feasTol;
        params.OptimalityTol = cobraParams.optTol;

        params = updateStructData(params,solverParams);

        if (isempty(MIQPproblem.csense))
            clear MIQPproblem.csense
            MIQPproblem.csense(1:length(b),1) = '=';
        else
            MIQPproblem.csense(MIQPproblem.csense == 'L') = '<';
            MIQPproblem.csense(MIQPproblem.csense == 'G') = '>';
            MIQPproblem.csense(MIQPproblem.csense == 'E') = '=';
            MIQPproblem.csense = MIQPproblem.csense(:);
        end

        if MIQPproblem.osense == -1
            MIQPproblem.osense = 'max';
        else
            MIQPproblem.osense = 'min';
        end

        MIQPproblem.vtype = vartype;
        MIQPproblem.Q = 0.5*sparse(MIQPproblem.F);
        MIQPproblem.modelsense = MIQPproblem.osense;
        [MIQPproblem.A,MIQPproblem.rhs,MIQPproblem.obj,MIQPproblem.sense] = deal(sparse(MIQPproblem.A),MIQPproblem.b,MIQPproblem.c,MIQPproblem.csense);
        resultgurobi = gurobi(MIQPproblem,params);
        % Bug A fix: keep the native status string in stat (stored as
        % solution.origStat) and the numeric canonical status in solStat (stored
        % as solution.stat); these were previously swapped.
        stat = resultgurobi.status;
        % native-to-canonical status translation is consolidated in mapSolverStatus
        solStat = mapSolverStatus('gurobi', 'MIQP', resultgurobi.status);

        if strcmp(resultgurobi.status,'OPTIMAL')
           if exist('resultgurobi.pi')
               [x,f,y] = deal(resultgurobi.x,resultgurobi.objval,resultgurobi.pi);
           else
               [x,f] = deal(resultgurobi.x,resultgurobi.objval);
           end
        end
        %%
   case 'ibm_cplex'
        % Free academic licenses for the IBM CPLEX solver can be obtained from
        % https://www.ibm.com/developerworks/community/blogs/jfp/entry/CPLEX_Is_Free_For_Students?lang=en
        CplexMIQPProblem = buildCplexProblemFromCOBRAStruct(MIQPproblem);
        [CplexMIQPProblem, logFile, logToFile] = setCplexParametersForProblem(CplexMIQPProblem,cobraParams,solverParams,'MIQP');
        
        %Update Tolerance According to actual setting
        cobraParams.feasTol = CplexMIQPProblem.Param.simplex.tolerances.feasibility.Cur;


        % optimize the problem
        Result = CplexMIQPProblem.solve();
        
        if logToFile
            % Close the output file
            fclose(logFile);
        end        

        % Get results
        stat = Result.status;
        % native-to-canonical status translation is consolidated in mapSolverStatus
        solStat = mapSolverStatus('ibm_cplex', 'MIQP', stat);
        if solStat == 1
            % Return solution if problem is feasible, bounded and optimal
            x = Result.x;
            f = osense*Result.objval;
        end
        if exist([pwd filesep 'clone1.log'],'file')
            delete('clone1.log')
        end        
        
    otherwise
        if isempty(solver)
            error('There is no solver for MIQP problems available');
        else
            error(['Unknown solver: ' solver]);
        end
end
%%
t = etime(clock, t_start);

% solver noise in continuous variables as exact zeros (zeroSolutionNoise); integer variables are kept
zeroNoiseReport = struct('applied', false, 'nZeroed', 0, 'nRestored', 0, 'maxEqualityChange', 0, ...
    'maxInequalityIncrease', 0, 'objectiveChange', 0);
if solStat == 1 && isfield(cobraParams, 'zeroNoise') && ~isempty(cobraParams.zeroNoise) && cobraParams.zeroNoise ...
        && numel(x) == size(A, 2)
    [x, zeroNoiseReport] = zeroSolutionNoise(struct('A', A, 'b', b, 'csense', csense, 'lb', lb, 'ub', ub, ...
        'c', c, 'F', F, 'vartype', vartype), x, cobraParams.feasTol, cobraParams.optTol);
    if zeroNoiseReport.nZeroed > 0 && ~isempty(f)
        % f is c'*x + 0.5*x'*F*x of the solver's vector
        f = f + zeroNoiseReport.objectiveChange;
    end
end

solution.obj = f;
solution.solver = solver;
solution.stat = solStat;
solution.origStat = stat;
solution.time = t;
solution.full = x;
solution.zeroNoise = zeroNoiseReport;
solution.solutionType = 'unknown';
