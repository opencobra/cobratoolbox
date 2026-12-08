function result = solveOptSolverProblem(problemType, A, b, c, F, lb, ub, csense, osense, solverName, problemTypeParams, solverParams)
% Solves a COBRA LP or QP through optSolver (Gurobi or MOSEK backend) via the `optsolver_solve` MEX gateway, and
% returns the result in COBRA's conventions. Called by `solveCobraLP` and `solveCobraQP` for the solvers
% `optSolver_gurobi` and `optSolver_mosek`.
%
% USAGE:
%
%    result = solveOptSolverProblem(problemType, A, b, c, F, lb, ub, csense, osense, solverName, problemTypeParams, solverParams)
%
% INPUTS:
%    problemType:        'LP' or 'QP'
%    A:                  `m x n` sparse constraint matrix
%    b:                  `m x 1` right-hand side
%    c:                  `n x 1` linear objective
%    F:                  `n x n` symmetric positive semidefinite quadratic term for 'QP' (objective
%                        `osense*c'*x + 0.5*x'*F*x`, minimised); `[]` for 'LP'
%    lb, ub:             `n x 1` variable bounds
%    csense:             `m x 1` char, 'E', 'L' or 'G' per row
%    osense:             -1 to maximise, 1 to minimise (LP); for QP the linear term is multiplied by `osense`
%    solverName:         'optSolver_gurobi' or 'optSolver_mosek'
%    problemTypeParams:  COBRA problem-type parameters (`parseSolverParameters`): `.feasTol`, `.optTol`,
%                        `.timeLimit`, `.printLevel`
%    solverParams:       solver-specific parameters: `.memLimitGB` (optional memory limit in GB), and any other
%                        field passed to the backend unchanged as a raw parameter (Gurobi or MOSEK parameter name
%                        and numeric value)
%
% OUTPUT:
%    result:             struct with fields
%
%                          * .x, .f - primal solution and objective value (COBRA's `f`)
%                          * .y, .w - duals of the rows and of the bounds, in the convention of the `gurobi`
%                            branches: stationarity `osense*c (+ F*x) - A'*y - w = 0`
%                          * .stat, .origStat, .origStatText - from `mapSolverStatus`; `.origStat` is the
%                            optSolver status name
%                          * .solverOutput - the `optsolver_solve` output struct
%
% NOTE:
%    Mapping (specs/20261115-173718-runmat-testall-optsolver/data-model.md):
%      rows: E -> rowLower = rowUpper = b; L -> rowLower = -Inf, rowUpper = b; G -> rowLower = b, rowUpper = Inf.
%      LP: sense 'max' when osense = -1, else 'min'; c unchanged; y = osense*out.y; w = osense*out.z.
%      QP: sense 'min'; linear term osense*c; Q = tril(F); y = osense*out.y; w = osense*out.z.
%      feasTol -> primalFeasTol; optTol (else feasTol) -> dualFeasTol, as setGurobiParam and setMosekParam use them;
%      timeLimit -> timeLimit; printLevel > 0 -> solverLog; memLimitGB -> memLimitGB.
%    No data is copied or densified here; the gateway passes the arrays to optSolver by reference.
%    Contract: specs/20261115-173718-runmat-testall-optsolver/contracts/optsolver-mex.md
%
% .. Author: - Feature 20261115-173718-runmat-testall-optsolver (T019).

backend = strrep(solverName, 'optSolver_', '');
if ~any(strcmp(backend, {'gurobi', 'mosek'}))
    error('COBRA:optSolver:unknownSolver', 'solveOptSolverProblem: unknown solver ''%s''.', solverName);
end
if ~any(strcmp(problemType, {'LP', 'QP'}))
    error('COBRA:optSolver:unsupportedProblemType', ...
        'solveOptSolverProblem: problem type ''%s'' is not supported through optSolver.', problemType);
end

[m, n] = size(A);
rowLower = b(:);
rowUpper = b(:);
isL = csense(:) == 'L';
isG = csense(:) == 'G';
rowLower(isL) = -Inf;
rowUpper(isG) = Inf;

problem = struct();
problem.A = sparse(A);
problem.rowLower = rowLower;
problem.rowUpper = rowUpper;
problem.lb = lb(:);
problem.ub = ub(:);
if strcmp(problemType, 'LP')
    problem.c = c(:);
    if osense == -1
        problem.sense = 'max';
    else
        problem.sense = 'min';
    end
else
    problem.c = osense * c(:);
    problem.sense = 'min';
    if ~isempty(F) && nnz(F) > 0
        problem.Q = tril(sparse(F));
    end
end
if numel(problem.c) ~= n || numel(rowLower) ~= m
    error('COBRA:optSolver:dimension', 'solveOptSolverProblem: c, b or csense does not match the size of A.');
end

options = struct();
options.backend = backend;
if isfield(problemTypeParams, 'feasTol') && ~isempty(problemTypeParams.feasTol)
    options.primalFeasTol = problemTypeParams.feasTol;
    options.dualFeasTol = problemTypeParams.feasTol;
end
if isfield(problemTypeParams, 'optTol') && ~isempty(problemTypeParams.optTol)
    options.dualFeasTol = problemTypeParams.optTol;
end
if isfield(problemTypeParams, 'timeLimit') && ~isempty(problemTypeParams.timeLimit) ...
        && isfinite(problemTypeParams.timeLimit)
    options.timeLimit = problemTypeParams.timeLimit;
end
options.solverLog = isfield(problemTypeParams, 'printLevel') && problemTypeParams.printLevel > 0;

rawNames = cell(0, 1);
rawValues = zeros(0, 1);
if isstruct(solverParams)
    solverFields = fieldnames(solverParams);
    for k = 1:numel(solverFields)
        name = solverFields{k};
        value = solverParams.(name);
        if strcmp(name, 'memLimitGB')
            if strcmp(backend, 'mosek')
                % MOSEK 11.2 has no memory-limit parameter (optSolver rejects the option for MOSEK)
                warning('COBRA:optSolver:unsupportedParameter', ...
                    'solveOptSolverProblem: memLimitGB is not supported by mosek and is not passed.');
            else
                options.memLimitGB = value;
            end
        elseif isnumeric(value) || islogical(value)
            if isscalar(value)
                rawNames{end + 1, 1} = name; %#ok<AGROW>
                rawValues(end + 1, 1) = double(value); %#ok<AGROW>
            else
                warning('COBRA:optSolver:unsupportedParameter', ...
                    'solveOptSolverProblem: parameter ''%s'' is not a scalar and is not passed to %s.', ...
                    name, backend);
            end
        else
            warning('COBRA:optSolver:unsupportedParameter', ...
                'solveOptSolverProblem: parameter ''%s'' is not numeric and is not passed to %s.', name, backend);
        end
    end
end
if ~isempty(rawNames)
    options.rawNames = char(rawNames);
    options.rawValues = rawValues;
end

out = optsolver_solve(problem, options);

native = struct('status', char(out.status), 'verification', char(out.verification), ...
    'limitReason', char(out.limitReason), 'verificationFailures', char(out.verificationFailures), ...
    'rawStatus', char(out.rawStatus));
[stat, origStatText] = mapSolverStatus(solverName, problemType, native);

result = struct();
result.x = out.x(:);
result.f = out.objective;
result.y = osense * out.y(:);
result.w = osense * out.z(:);
result.stat = stat;
result.origStat = native.status;
result.origStatText = origStatText;
result.solverOutput = out;
end
