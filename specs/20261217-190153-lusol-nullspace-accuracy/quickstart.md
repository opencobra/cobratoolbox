# Quickstart: validate the nullspace fix

Prerequisites: COBRA initialised (`initCobraToolbox(false)`), LUSOL on the path, Unix.

1. New and existing unit tests (MATLAB, repo root):
   `runTests` on `test/verifiedTests/analysis/testNullspace/testGetNullSpace.m`, then testNullspace, testNullspaceLUSOLapply2Modes, testNullSpaceOperator, testNullSpaceOperatorApply, testGetRankLUSOL, testCheckNullspaceBasis, testNullspaceAccuracyTarget, testGreedyExtremeRayBasis. Expected: all pass.
2. Harvey nullspace (documented check, data outside the repo): run `reproduceHarveyNullspace.m` in this folder with `SPC_SCRATCH` pointing at `harveyNL.mat` (built by feature 20261217-001148's `prepareHarveyNL.m`). Expected: 2,218 columns, residual ≤ 1e-12, no warning, a few seconds.
3. Harvey greedy (documented check): run `reproduceHarveyGreedy.m`. Expected: the greedy's linear basis residual at rounding level, and no `pooledFellBack` caused by it.
4. Forced failure: `getNullSpace(A, 0, struct('tol', 0))` warns `getNullSpace:inaccurate`; with `'onInaccurate', 'error'` it errors.
