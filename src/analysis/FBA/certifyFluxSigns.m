function [signClass, margin, report] = certifyFluxSigns(model, v, param)
% Classifies each entry of a flux vector as zero, certified forward,
% certified reverse, or undecided, by constructing an exactly feasible flux
% (a witness) with the same sign pattern.
%
% A nonzero entry v_j is certified when a correction Delta, supported on the
% nonzero entries of `v` that have room inside their bounds, makes `v` +
% Delta satisfy the constraint rows and the bounds to `certTol`, with
% |Delta_j| < |v_j| and |v_j + Delta_j|·max_i|A_ij| > `certTol` (an entry
% the witness leaves at the scale of the tolerance may be zero in the exact
% solution). Then an (exactly, to roundoff) feasible flux exists in
% which reaction j carries flux in the direction of v_j. The per-entry
% margin is |Delta_j|. A reaction whose bounds exclude zero (lb > 0 or
% ub < 0) is certified by its bounds when `v` meets them to `feasTol`.
% Entries that cannot be certified are undecided. If the correction cannot
% satisfy some rows, the entries of those rows that may be zero are set to
% zero in the witness, become undecided, and the rest is corrected again, so
% a few such rows do not leave every entry undecided.
%
% USAGE:
%
%    [signClass, margin, report] = certifyFluxSigns(model, v, param)
%
% INPUTS:
%    model:       Structure with fields:
%
%                   * .S - `m` x `n` stoichiometric matrix
%                   * .lb - `n` x 1 lower bounds
%                   * .ub - `n` x 1 upper bounds
%
%    v:           `n` x 1 finite flux vector (e.g. a cycle-free flux)
%
% OPTIONAL INPUTS:
%    model.b:       `m` x 1 right hand side (default: zeros)
%    model.csense:  `m` x 1 character array, 'E', 'L' or 'G' (default: all 'E')
%    model.C:       `k` x `n` coupling constraint matrix (default: none)
%    model.d:       `k` x 1 coupling right hand side (default: zeros)
%    model.dsense:  `k` x 1 character array, 'E', 'L' or 'G' (default: all 'L')
%    param:         Structure with fields:
%
%                   * .certTol - tolerance on the residuals of the witness (default: 1e-9)
%                   * .feasTol - tolerance for bound-forced entries (default: getCobraSolverParams('LP', 'feasTol'))
%                   * .printLevel - (default: 0)
%
% OUTPUTS:
%    signClass:   `n` x 1 int8: 0 zero, 1 certified forward, -1 certified reverse, 2 undecided
%    margin:      `n` x 1 per-entry margin: |Delta_j| for certified entries,
%                 0 for zero entries and entries certified by their bounds, Inf for undecided entries
%    report:      Structure with fields:
%
%                   * .residualBefore - largest row residual (or violation) of `v`
%                   * .residualAfter - largest row residual (or violation) of the witness
%                   * .nZero, .nForward, .nReverse, .nUndecided, .nForcedByBounds - counts
%                   * .method - 'normal' (regularised normal equations with refinement), 'lsqminnorm', or 'none'
%                   * .correctedFlux - the witness `v` + Delta (equal to the clipped `v` if no correction was needed)
%                   * .witnessFeasible - true if the witness meets the rows and bounds to `certTol`
%
% NOTE:
%    Loop flux is exactly feasible, so it is certified like any other flux:
%    certify a cycle-free flux (e.g. from cycleFreeFlux) to make
%    thermodynamic claims. Rows that are equalities, and inequality rows
%    that are active or violated (slack <= feasTol), are corrected as
%    equalities; the other inequality rows are checked afterwards. An
%    entry that a correction would move outside its bounds, by any amount,
%    keeps its previous value and the correction is repeated without it.
%    No optimisation solver is called.
%
% EXAMPLE:
%
%    sol = optimizeCbModel(model);
%    [signClass, margin] = certifyFluxSigns(model, sol.v);
%    certifiedActive = signClass == 1 | signClass == -1;
%
% .. Author: - Ronan Fleming, 2026 (certified-zero feature)

UNDECIDED = int8(2);   % code of the undecided class

if ~exist('param', 'var') || isempty(param)
    param = struct();
end
if ~isfield(param, 'certTol')
    param.certTol = 1e-9;
end
if ~isfield(param, 'feasTol')
    param.feasTol = getCobraSolverParams('LP', 'feasTol');
end
if ~isfield(param, 'printLevel')
    param.printLevel = 0;
end
certTol = param.certTol;
feasTol = param.feasTol;

[mS, n] = size(model.S);
if ~isvector(v) || numel(v) ~= n || numel(model.lb) ~= n || numel(model.ub) ~= n
    error('COBRA:certifyFluxSigns:dimension', ...
        'certifyFluxSigns: v, model.lb and model.ub must have %d entries (columns of model.S).', n);
end
if any(~isfinite(v))
    error('COBRA:certifyFluxSigns:nonFinite', 'certifyFluxSigns: v must be finite.');
end
v = full(v(:));
lb = full(model.lb(:));
ub = full(model.ub(:));

% constraint rows A*w (sense) rhs
if isfield(model, 'b') && ~isempty(model.b)
    rhs = full(model.b(:));
else
    rhs = zeros(mS, 1);
end
if isfield(model, 'csense') && ~isempty(model.csense)
    sense = model.csense(:);
else
    sense = repmat('E', mS, 1);
end
A = model.S;
if isfield(model, 'C') && ~isempty(model.C)
    k = size(model.C, 1);
    A = [A; model.C];
    if isfield(model, 'd') && ~isempty(model.d)
        rhs = [rhs; full(model.d(:))];
    else
        rhs = [rhs; zeros(k, 1)];
    end
    if isfield(model, 'dsense') && ~isempty(model.dsense)
        sense = [sense; model.dsense(:)];
    else
        sense = [sense; repmat('L', k, 1)];
    end
end
if numel(rhs) ~= size(A, 1) || numel(sense) ~= size(A, 1)
    error('COBRA:certifyFluxSigns:dimension', 'certifyFluxSigns: b/d and csense/dsense must match the rows of S and C.');
end

signClass = zeros(n, 1, 'int8');
margin = zeros(n, 1);
isNonzero = v ~= 0;

% entries certified by their bounds alone
forcedFwd = isNonzero & lb > 0 & v >= lb - feasTol;
forcedRev = isNonzero & ub < 0 & v <= ub + feasTol;

% witness: start from v clipped to its bounds
w = min(max(v, lb), ub);
residualBefore = localViolation(A, v, rhs, sense);

% rows corrected as equalities: 'E', and inequality rows that are active or violated
Aw = A * w;
isTarget = sense == 'E' | (sense == 'L' & Aw - rhs >= -feasTol) | (sense == 'G' & rhs - Aw >= -feasTol);
free = w ~= 0 & w > lb & w < ub;

method = 'none';
witnessFeasible = false;
mayBeZero = lb <= 0 & ub >= 0 & ~forcedFwd & ~forcedRev;
for pass = 1:50
    r = A(isTarget, :) * w - rhs(isTarget);
    if all(abs(r) <= certTol)
        delta = zeros(n, 1);
    else
        AF = A(isTarget, free);
        [deltaF, method] = localLeastNorm(AF, -r, certTol);
        delta = zeros(n, 1);
        delta(free) = deltaF;
    end
    wNew = w + delta;
    % an entry moved outside its bounds by any amount is held, not clipped: clipping it would
    % leave a residual of up to certTol times its coefficients, which the rows then fail
    outside = free & (wNew < lb | wNew > ub);
    if any(outside)
        free(outside) = false;   % hold those entries fixed and correct again
        continue
    end
    w = min(max(wNew, lb), ub);
    [violation, rowViolation] = localViolation(A, w, rhs, sense);
    if violation <= certTol
        witnessFeasible = true;
        break
    end
    % rows the correction cannot satisfy: their entries are set to zero in the witness (they
    % become undecided) and the rest is corrected again, so a few such rows do not leave
    % every entry undecided
    drop = w ~= 0 & mayBeZero & (abs(A(rowViolation > certTol, :))' * ones(nnz(rowViolation > certTol), 1)) ~= 0;
    if ~any(drop)
        break
    end
    w(drop) = 0;
    free(drop) = false;
end
residualAfter = localViolation(A, w, rhs, sense);

Delta = w - v;
if witnessFeasible
    % an entry the witness leaves at the scale of certTol may be zero in the exact solution
    colScale = ones(n, 1);   % a model without rows: max over no rows would be empty
    if size(A, 1) > 0
        colScale = full(max(abs(A), [], 1))';
    end
    colScale(colScale == 0) = 1;
    certified = isNonzero & sign(w) == sign(v) & abs(Delta) < abs(v) & abs(w) .* colScale > certTol;
else
    certified = false(n, 1);
end
signClass(certified) = int8(sign(v(certified)));
margin(certified) = abs(Delta(certified));
signClass(forcedFwd) = int8(1);
signClass(forcedRev) = int8(-1);
margin(forcedFwd | forcedRev) = 0;
undecided = isNonzero & ~certified & ~forcedFwd & ~forcedRev;
signClass(undecided) = UNDECIDED;
margin(undecided) = Inf;

report.residualBefore = residualBefore;
report.residualAfter = residualAfter;
report.nZero = nnz(~isNonzero);
report.nForward = nnz(signClass == 1);
report.nReverse = nnz(signClass == -1);
report.nUndecided = nnz(undecided);
report.nForcedByBounds = nnz(forcedFwd | forcedRev);
report.method = method;
report.correctedFlux = w;
report.witnessFeasible = witnessFeasible;
if param.printLevel > 0
    fprintf('certifyFluxSigns: %d zero, %d forward, %d reverse, %d undecided (residual %.2e -> %.2e, %s).\n', ...
        report.nZero, report.nForward, report.nReverse, report.nUndecided, residualBefore, residualAfter, method);
end
end

function [violation, res] = localViolation(A, w, rhs, sense)
% largest equality residual or inequality violation
if isempty(A)
    violation = 0;
    res = zeros(0, 1);
    return
end
Aw = A * w;
res = zeros(size(rhs));
isE = sense == 'E';
isL = sense == 'L';
isG = sense == 'G';
res(isE) = abs(Aw(isE) - rhs(isE));
res(isL) = max(0, Aw(isL) - rhs(isL));
res(isG) = max(0, rhs(isG) - Aw(isG));
violation = max([0; res]);
end

function [x, method] = localLeastNorm(A, r, certTol)
% least-norm x with A*x = r: regularised normal equations with iterative
% refinement, falling back to lsqminnorm
x = zeros(size(A, 2), 1);
method = 'normal';
if isempty(A) || nnz(A) == 0
    return
end
K = A * A';
mu = 1e-12 * max(1, full(max(abs(diag(K)))));
K = K + mu * speye(size(K, 1));
warnState = warning('off', 'MATLAB:nearlySingularMatrix');
restoreWarnings = onCleanup(@() warning(warnState));
previous = Inf;
for refinement = 1:10
    residual = r - A * x;
    current = max(abs(residual));
    if current <= certTol / 10 || current > previous / 2
        break   % converged, or stalled (rows the free entries cannot reach)
    end
    previous = current;
    y = K \ residual;
    if any(~isfinite(y))
        break
    end
    x = x + A' * y;
end
if max(abs(r - A * x)) > certTol
    % rank-deficient or badly conditioned: minimum-norm least squares
    % (the toolbox's own lsqr.m shadows MATLAB's, so lsqminnorm is used)
    method = 'lsqminnorm';
    x = lsqminnorm(A, r);
end
end
