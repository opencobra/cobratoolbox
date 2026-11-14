# Quickstart: validating the orthogonal bias

Run every check in a fresh `matlab -batch` process. `startup.m` initialises the main clone; when the tree under
test is a different worktree, remove the main clone from the path and reset `CBT_INITIALIZED` first, as in
feature 20261107-133937.

## 1. Bit-for-bit with the bias off (SC-004)

`testGreedyExtremeRayBasis` loads `greedyBiasOffBaseline.mat`. The fixture was recorded from the pre-change
function with a fixed seed. The test runs with `param.orthogonalBias = false` and asserts `isequal` on
`Zpos`, `raysFound` and `nLPSolves`.

## 2. Unit tests (SC-003, SC-005, US4)

```matlab
initCobraToolbox(false)
for t = {'testGreedyExtremeRayBasis','testGreedyExtremeRayBasisResume','testCheckNullspaceBasis','testNullspaceAccuracyTarget'}
    r = runScriptFile(which([t{1} '.m'])); disp([t{1} ': ' r.status])
end
```

Expected: all pass. The new assertions:
- `status.nBiasedObjectives > 0` and `status.orthogonalBias = 'on'` on a multi-ray fixture;
- `nBiasedObjectives = 0` with the bias off;
- `'notInitialised'` when `maxElementsForSpectrum` is set below `nVar*d`;
- the structural fixture G1 still reports `shortfallKind = 'structural'`.

## 3. Recon3D benchmark (SC-001, SC-002, SC-006)

The script is `research/benchmarkBias.m`. It loads
`~/drive/sbgCloud/projects/variationalKinetics/data/Recon3T/Recon3DModel_301_xomics_input_VK_withL.mat`, with
`internalStoichiometriMatrixLeftNullspace = 1`, gurobi, and seeds 20261114 to 20261118. Two sets of runs:
- **Full and tail runs**, with the bias off and on, as in research R1. Expected: median tail `nLPSolves` with
  the bias is at most half that without it, and median full-run time does not increase.
- **Tight budget**: `maxNewBasisTime` is set to the recorded value at which the unbiased search restarts in at
  least 3 of 5 seeds. Expected: the biased search completes with `nRestarts = 0` in at least 4 of 5 seeds.

The script also measures:
- **Overhead**: the time in the bias code per draw against the mean LP time (expected at most 10%).
- **Accuracy**: every run's `status.residualAbsolute <= status.acceptanceTarget` and `Zpos >= 0`.

Output goes to `results/20261114-greedy-orthogonal-directions/`, and curated numbers to `measurements/`.
