function harveyBaseline(seed, maxTime, tag)
% harveyBaseline  R1: the current greedyExtremeRayBasis on the prepared Harvey instance.
% Records completeness, basis weight (nnz), largest row support, residual, LP solves and wall time.
% Input: results/20261114-sparse-left-nullspace-basis/cache/harveyPreparedN.mat (extracted from the
% variationalKinetics prepareHarveyConsistentModel output, 57,974 x 78,375, left nullity 2,215).
root = '/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox/results/20261114-sparse-left-nullspace-basis';
L = load(fullfile(root, 'cache', 'harveyPreparedN.mat'), 'model');
param = struct('internalStoichiometriMatrixLeftNullspace', 1, 'solver', 'gurobi', 'printLevel', 1, ...
    'maxTime', maxTime, 'checkpointFile', fullfile(root, 'research', ['harveyCheckpoint_' tag '.mat']));
rng(seed, 'twister');
t = tic;
[Zpos, ~, status] = greedyExtremeRayBasis(L.model, param);
elapsed = toc(t);
reportBasis('HARVEY', tag, seed, Zpos, status, elapsed);
save(fullfile(root, 'research', ['harveyBasis_' tag '.mat']), 'Zpos', 'status', 'elapsed', 'seed', '-v7.3');
end

function reportBasis(label, tag, seed, Zpos, status, elapsed)
rowSupport = full(sum(Zpos ~= 0, 2));
rowMax = full(max(abs(Zpos), [], 2));
rowSupportRel = full(sum(abs(Zpos) > 1e-12 * rowMax, 2));
fprintf(['%s tag=%s seed=%d outcome=%s rays=%d/%d nLPSolves=%d elapsed=%.1f nnz=%d nnzRel=%d ', ...
    'maxRow=%d medianRow=%g worst=%.3g target=%.3g nonNeg=%d\n'], label, tag, seed, status.outcome, ...
    status.raysFound, status.raysExpected, status.nLPSolves, elapsed, sum(rowSupport), sum(rowSupportRel), ...
    max(rowSupport), median(rowSupport), full(max(status.residualAbsolute)), status.acceptanceTarget, ...
    full(all(Zpos(:) >= 0)));
end
