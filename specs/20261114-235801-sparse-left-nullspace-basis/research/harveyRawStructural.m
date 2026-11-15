function harveyRawStructural(maxTime, codeDir)
% harveyRawStructural  T003: the raw Harvey 1.04c internal N (089 build, 58,060 x 78,481), run through
% greedyExtremeRayBasis to record its structural shortfall.
% Source: harveyN.mat, which variationalKinetics d089HarveyStallDiag cached when it rebuilt N exactly as
% buildVKWholeBodyInstances steps 1-10 do. Its fingerprint is checked against the 089 checkpoint ckpt2206.mat.
% A copy is kept under results/.../cache/. codeDir, if not empty, is put first on the path, so that the
% unmodified function (develop 7c037df16) can be run while the working tree is edited.
root = '/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox/results/20261114-sparse-left-nullspace-basis';
m089 = '/tmp/claude-1000/-home-rfleming-drive-sbgCloud-projects-variationalKinetics-repo/efcd86bd-6e8f-452f-ba8b-da406eed5c55/scratchpad/m089';
if ~isempty(codeDir)
    addpath(codeDir, '-begin');
end
fprintf('greedyExtremeRayBasis: %s\n', which('greedyExtremeRayBasis'));
cacheFile = fullfile(root, 'cache', 'harveyRawN.mat');
if ~isfile(cacheFile)
    copyfile(fullfile(m089, 'harveyN.mat'), cacheFile);
end
L = load(cacheFile, 'N');
N = L.N;
fingerprint = [size(N, 1), size(N, 2), nnz(N), full(sum(abs(N(:))))];
C = load(fullfile(m089, 'ckpt2206.mat'));
fprintf('N %d x %d, nnz %d; fingerprint matches 089 checkpoint: %d\n', size(N), nnz(N), ...
    isequal(fingerprint, C.operativeFingerprint));
model = struct('S', N, 'SConsistentRxnBool', true(size(N, 2), 1));
param = struct('internalStoichiometriMatrixLeftNullspace', 1, 'solver', 'gurobi', 'printLevel', 1, ...
    'maxTime', maxTime, 'checkpointFile', fullfile(root, 'research', 'harveyRawCheckpoint.mat'));
rng(20261115, 'twister');
t = tic;
[Zpos, ~, status] = greedyExtremeRayBasis(model, param);
elapsed = toc(t);
rowSupport = full(sum(Zpos ~= 0, 2));
fprintf(['HARVEYRAW outcome=%s reason=%s shortfallKind=%s attainable=%d rays=%d/%d nLPSolves=%d ' ...
    'elapsed=%.1f nnz=%d maxRow=%d worst=%.3g target=%.3g\n'], status.outcome, status.terminationReason, ...
    status.shortfallKind, status.attainableDimension, status.raysFound, status.raysExpected, ...
    status.nLPSolves, elapsed, sum(rowSupport), max(rowSupport), full(status.residualAbsolute), ...
    status.acceptanceTarget);
save(fullfile(root, 'research', 'harveyRawBasis_baseline.mat'), 'Zpos', 'status', 'elapsed', '-v7.3');
end
