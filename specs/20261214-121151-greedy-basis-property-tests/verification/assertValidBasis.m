function verdict = assertValidBasis(model, Zpos, status, param, label, checkExtreme, mustPass)
% Judges a returned basis by the properties every valid answer has, never against a stored basis:
% a non-negative nullspace basis is not unique (each ray can be rescaled by any positive factor, an
% integer basis by any positive integer, and other extreme rays can replace it), so which one is
% returned depends on the seed, the LP solver and the numerical libraries.
% Properties, in this order: the run is complete; checkNullspaceBasis finds the basis valid (non-negative,
% every ray within the acceptance target greedyExtremeRayBasis certifies against, full rank); rank, rays,
% nullity and status.raysFound agree; and, if checkExtreme, every ray is extreme (the restriction of
% the operative matrix to its support has nullity 1). checkExtreme only where every ray comes from
% the LUSOL seed or the LP search, the rays the function documents as extreme.
% mustPass = true asserts; false returns the verdict for negative controls. Identical text in
% testGreedyExtremeRayBasis.m and testGreedyExtremeRayBasisResume.m (feature 20261214-121151).
if ~exist('checkExtreme', 'var') || isempty(checkExtreme)
    checkExtreme = false;
end
if ~exist('mustPass', 'var') || isempty(mustPass)
    mustPass = true;
end
leftRight = 'left';
if isfield(param, 'leftRight')
    leftRight = param.leftRight;
end
checkParam = struct('printLevel', 0, 'leftRight', leftRight);
for name = {'internalStoichiometriMatrixLeftNullspace', 'feasTol'}
    if isfield(param, name{1})
        checkParam.(name{1}) = param.(name{1});
    end
end
report = checkNullspaceBasis(model, Zpos, checkParam);

% rays as rows, on the operative matrix built as checkNullspaceBasis builds it
Sop = model.S;
if isfield(checkParam, 'internalStoichiometriMatrixLeftNullspace') && checkParam.internalStoichiometriMatrixLeftNullspace
    Sop = model.S(:, model.SConsistentRxnBool);
end
rays = Zpos;
if strcmp(leftRight, 'right')
    Sop = Sop';
    rays = Zpos';
end
nRays = size(rays, 1);

verdict.complete = strcmp(status.outcome, 'complete');
verdict.outcome = report.outcome;
verdict.countsMatch = report.rankB == nRays && nRays == report.nullity && status.raysFound == report.nullity;
verdict.nonExtreme = [];
if checkExtreme
    for i = 1:nRays
        support = full(rays(i, :) > 0);
        if nnz(support) - rank(full(Sop(support, :))) ~= 1
            verdict.nonExtreme(end + 1) = i;
        end
    end
end

if ~verdict.complete
    verdict.failed = 'incomplete';
    verdict.message = sprintf('%s: the run is %s, not complete.', label, status.outcome);
elseif ~strcmp(report.outcome, 'valid')
    verdict.failed = report.outcome;
    verdict.message = sprintf('%s: %s', label, report.message);
elseif ~verdict.countsMatch
    verdict.failed = 'count';
    verdict.message = sprintf('%s: %d rays of rank %d, nullity %d, raysFound %d; all four must agree.', ...
        label, nRays, report.rankB, report.nullity, status.raysFound);
elseif ~isempty(verdict.nonExtreme)
    verdict.failed = 'nonExtreme';
    verdict.message = sprintf('%s: not an extreme ray of the cone: ray(s) %s.', label, mat2str(verdict.nonExtreme));
else
    verdict.failed = '';
    verdict.message = sprintf('%s: valid, %d rays.', label, nRays);
end
if mustPass
    assert(isempty(verdict.failed), '%s', verdict.message);
end
end
