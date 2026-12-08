# Quickstart: validating the sparse basis

Run each check in a fresh `matlab -batch` process. `startup.m` initialises the main clone. When the tree under
test is a different worktree, take the main clone off the path and reset `CBT_INITIALIZED` first, as in
feature 20261107-133937.

## 1. Near the minimum on a fixture (SC-002)

`testGreedyExtremeRayBasis` loads `greedySparseFixture.mat`, which holds the ecoli_core internal S and its exact
minimum basis weight, 238 (`research/exactMinBasis.m`). With the default `param`, it asserts that `nnz(Zpos)` is
below the aim-off weight for the same seed and at most 242 (2% above the minimum), with `'complete'`, the accuracy
target and non-negativity.

## 2. Bit-for-bit with the aim off (SC-004)

The existing `greedyBiasOffBaseline.mat` section runs with `orthogonalBias = false` and `sparseBasis = false`,
and asserts `isequal` on `Zpos`, `raysFound` and `nLPSolves`.

## 3. Unit tests (SC-003, SC-006)

```matlab
initCobraToolbox(false)
for t = ["testGreedyExtremeRayBasis","testGreedyExtremeRayBasisResume","testCheckNullspaceBasis","testNullspaceAccuracyTarget"]
    r = runScriptFile(which(t + ".m")); disp(t + ": " + r.status)
end
```

Then the fast-mode `testAll`, before (develop 7c037df16) and after. No test that passed before may fail after.

## 4. Recon3D (SC-007)

`research/benchmarkSparse.m recon3d`: 5 seeds, aim off and on. It records the weight, the largest row, the LP
solves, the wall time, the residual and non-negativity. Expected: the median weight is lower and the median time
at most 2x.

## 5. Harvey (SC-001, SC-005, US1 scenario 2)

`research/benchmarkSparse.m harvey` uses the prepared instance from the cache (research R0), aim off (R1
baseline) and aim on. The number of seeds is set by the wall time and recorded. Expected:
- complete (2,215 rays);
- within the 8 h budget;
- weight recorded against the baseline, 112,547 at 2,200 rays (no fixed margin).

The raw 1.04c instance, with the aim on, must give `'incomplete'` and `'structural'`, as without the aim.
