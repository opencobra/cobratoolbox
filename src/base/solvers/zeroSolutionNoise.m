function [x, report] = zeroSolutionNoise(problem, x, feasTol, optTol)
% Sets to exactly zero the entries of an optimal primal solution that the
% tolerances of the solve cannot tell apart from zero (solver noise).
%
% An entry x_j is noise if the solution with x_j set to zero, jointly with
% the other noise entries, still meets the tolerances the solver was asked
% to meet: every equality row changes by at most `feasTol`, no inequality
% row's violation grows beyond max(`feasTol`, its violation before), and the
% objective changes by at most `optTol` * max(1, |objective|). Only entries
% whose bounds admit zero (lb <= 0 <= ub) are zeroed: a bound that excludes
% zero, however small, is never overridden. Integer and binary variables are
% never zeroed. Entries that are not zeroed are returned bit-identical.
%
% USAGE:
%
%    [x, report] = zeroSolutionNoise(problem, x, feasTol, optTol)
%
% INPUTS:
%    problem:     Structure with fields:
%
%                   * .A - `m` x `n` constraint matrix
%                   * .b - `m` x 1 right hand side
%                   * .csense - `m` x 1 character array, 'E', 'L' or 'G' per row (empty: all 'E')
%                   * .lb - `n` x 1 lower bounds
%                   * .ub - `n` x 1 upper bounds
%                   * .c - `n` x 1 linear objective coefficients
%
%    x:           `n` x 1 finite primal vector (an optimal solution of `problem`)
%    feasTol:     Positive scalar, the feasibility tolerance of the solve
%    optTol:      Positive scalar, the optimality tolerance of the solve
%
% OPTIONAL INPUTS:
%    problem.F:        `n` x `n` matrix of the quadratic objective term 0.5*x'*F*x (default: none)
%    problem.vartype:  `n` x 1 character array, 'C', 'I' or 'B' per variable (default: all 'C')
%
% OUTPUTS:
%    x:           The input vector with the noise entries set to exactly 0
%    report:      Structure with fields:
%
%                   * .applied - true
%                   * .nZeroed - number of entries set to zero
%                   * .nRestored - number of candidates kept because zeroing them jointly broke a tolerance
%                   * .maxEqualityChange - largest absolute change of an equality row
%                   * .maxInequalityIncrease - largest increase of an inequality row violation
%                   * .objectiveChange - change of c'*x (+ 0.5*x'*F*x)
%
% NOTE:
%    Candidates are the continuous entries with |x_j| * max_i |A_ij| <= feasTol
%    (|x_j| <= feasTol for a column without nonzeros) whose bounds admit zero.
%    If zeroing all of them breaks a tolerance, they are restored in decreasing
%    order of their largest row effect, ties broken by index, until the
%    tolerances hold. Residuals are absolute. No optimisation solver is called.
%
% EXAMPLE:
%
%    LP = buildOptProblemFromModel(model);
%    sol = solveCobraLP(LP, 'zeroNoise', 0);
%    [x, report] = zeroSolutionNoise(LP, sol.full, 1e-6, 1e-6);
%
% .. Author: - Ronan Fleming, 2026 (certified-zero feature)

[m, n] = size(problem.A);
if ~isfield(problem, 'csense') || isempty(problem.csense)
    problem.csense = repmat('E', m, 1);   % no constraint senses: equalities, as the solver interfaces read them
end
if ~isvector(x) || numel(x) ~= n || numel(problem.lb) ~= n || numel(problem.ub) ~= n || numel(problem.c) ~= n ...
        || numel(problem.b) ~= m || numel(problem.csense) ~= m
    error('COBRA:zeroSolutionNoise:dimension', ...
        'zeroSolutionNoise: x, lb, ub and c must have %d entries, and b and csense %d entries.', n, m);
end
if any(~isfinite(x))
    error('COBRA:zeroSolutionNoise:nonFinite', 'zeroSolutionNoise: x must be finite.');
end
x = x(:);
A = problem.A;
b = full(problem.b(:));
csense = problem.csense(:);
lb = full(problem.lb(:));
ub = full(problem.ub(:));
c = full(problem.c(:));
hasF = isfield(problem, 'F') && ~isempty(problem.F) && nnz(problem.F) > 0;
if isfield(problem, 'vartype') && ~isempty(problem.vartype)
    isContinuous = upper(problem.vartype(:)) == 'C';
else
    isContinuous = true(n, 1);
end

report = struct('applied', true, 'nZeroed', 0, 'nRestored', 0, 'maxEqualityChange', 0, ...
    'maxInequalityIncrease', 0, 'objectiveChange', 0);

% column scale a_j = max_i |A_ij|, 1 for an all-zero column
if m > 0
    a = full(max(abs(A), [], 1))';
else
    a = zeros(n, 1);
end
a(a == 0) = 1;

candidate = x ~= 0 & isContinuous & lb <= 0 & ub >= 0 & abs(x) .* a <= feasTol;
if ~any(candidate)
    return
end

% rows and their violation before zeroing
Ax = A * x;
isE = csense == 'E';
isL = csense == 'L';
isG = csense == 'G';
violationBefore = zeros(m, 1);
violationBefore(isL) = max(0, Ax(isL) - b(isL));
violationBefore(isG) = max(0, b(isG) - Ax(isG));
allowedViolation = max(feasTol, violationBefore);

objective = c' * x;
if hasF
    Fx = problem.F * x;
    objective = objective + 0.5 * x' * Fx;
end
allowedObjectiveChange = optTol * max(1, abs(objective));

% candidates in order of restoration: largest row effect first, ties by index
Z = find(candidate);
[~, order] = sortrows([-abs(x(Z)) .* a(Z), Z]);
Z = Z(order);

keep = false(numel(Z), 1);
for k = 0:numel(Z)
    if k > 0
        keep(k) = true;        % restore the k-th largest-effect candidate
    end
    zeroed = Z(~keep);
    if isempty(zeroed)
        break
    end
    d = zeros(n, 1);
    d(zeroed) = x(zeroed);     % x_new = x - d
    delta = -(A * d);
    AxNew = Ax + delta;
    violationAfter = zeros(m, 1);
    violationAfter(isL) = max(0, AxNew(isL) - b(isL));
    violationAfter(isG) = max(0, b(isG) - AxNew(isG));
    objectiveChange = -c' * d;
    if hasF
        objectiveChange = objectiveChange - d' * Fx + 0.5 * d' * (problem.F * d);
    end
    if all(abs(delta(isE)) <= feasTol) && all(violationAfter <= allowedViolation) ...
            && abs(objectiveChange) <= allowedObjectiveChange
        x(zeroed) = 0;
        report.nZeroed = numel(zeroed);
        report.nRestored = nnz(keep);
        if any(isE)
            report.maxEqualityChange = max(abs(delta(isE)));
        end
        if any(~isE)
            report.maxInequalityIncrease = max(0, max(violationAfter(~isE) - violationBefore(~isE)));
        end
        report.objectiveChange = objectiveChange;
        return
    end
end
report.nRestored = numel(Z);
end
