% Reproducibility check for feature 20261217-190153-lusol-nullspace-accuracy (SC-005).
%
% Runs greedyExtremeRayBasis on Harvey's stoichiometrically consistent N with the 2,207
% held conservation rays (rows 1:2207 of L, each scaled to sum 1) as param.initialBasis,
% as runHarveyGreedyFixedZ.m in feature 20261217-001148 but with the repository's
% getNullSpace (no shadow copy on the path). Before this feature the pooled completion
% fell back (remainingDirections = 'pooledFellBack') because the LUSOL nullspace basis
% had one inaccurate column; with the fix it is expected to complete.
%
% Data: harveyNL.mat with variables N and L (see feature 20261217-001148, exploration);
% not in the repository. Set SPC_SCRATCH to the folder that holds it. Needs gurobi.
%
% Expected output: reproduceHarveyGreedy-expected.md.

dataDir = getenv('SPC_SCRATCH');
load([dataDir filesep 'harveyNL.mat'], 'N', 'L');
fprintf('getNullSpace in use: %s\n', which('getNullSpace'));
changeCobraSolver('gurobi', 'LP', 0);
model = struct('S', N, 'SConsistentRxnBool', true(size(N, 2), 1));
heldRays = L(1:2207, :);
heldRays = heldRays ./ sum(heldRays, 2);
param = struct('maxTime', 7200, 'maxNewBasisTime', 7200, 'printLevel', 1, 'solver', 'gurobi', ...
    'initialBasis', heldRays);
t = tic;
[B, ~, status] = greedyExtremeRayBasis(model, param);
elapsed = toc(t);
rowSupport = sort(full(sum(B ~= 0, 2)), 'descend');
% the nullity of N' is 2,218 (rank 55,765 of 57,983 rows)
fprintf('RESULT rows %d of 2218, nnz %d, densest %s, max |B*N| %.3g, %.0f s\n', size(B, 1), ...
    nnz(B), mat2str(rowSupport(1:min(12, end))'), full(max(max(abs(B * N)))), elapsed);
statusNames = fieldnames(status);
for k = 1:numel(statusNames)
    value = status.(statusNames{k});
    if ischar(value) || (isscalar(value) && (isnumeric(value) || islogical(value)))
        fprintf('STATUS %s = %s\n', statusNames{k}, num2str(value));
    end
end
