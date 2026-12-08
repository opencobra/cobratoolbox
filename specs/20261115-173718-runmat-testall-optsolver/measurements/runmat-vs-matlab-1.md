# RunMat versus MATLAB, measurement 1 (2026-11-15)

## Runs

| | RunMat harness | MATLAB fast-mode `testAll` |
|---|---|---|
| Commit | this branch at `202d23efa` (`results/runmat-testAll/full-nosolvers-a/run.json`) | this branch, started at `202d23efa` (T022) |
| Runtime | RunMat 0.6.2 `dabf48a44`, built against the system HDF5 | MATLAB R2026a, agent-mode start-up |
| Solvers | `--no-solvers` | the start-up defaults (gurobi, mosek) |
| Command | `test/runtimeCompatibility/RunMat/runTestAllRunMat.sh --no-solvers` (twice, `-a` and `-b`) | `results/20261115-runmat-testall-optsolver/tools/runSuite.sh` with `COBRA_RUNMAT_RESULTS` |
| Tests | 631, one line each | 631, one line each |

Comparison: `test/runtimeCompatibility/RunMat/compareRunMatMatlab.sh` (full output in
`results/20261115-runmat-testall-optsolver/compare-1.txt`, gitignored).

## Result

| RunMat status | MATLAB status | Tests |
|---|---|---|
| not runnable | passed | 603 |
| not runnable | skipped | 28 |

- Tests present in only one file: none.
- The two RunMat runs gave identical statuses (SC-002).
- Every RunMat line has the same reason: `runmatStartup` → `initCobraToolbox(false, 'runmat')` stops in
  `descFileRead` (`RunMat:SliceNonTensor`, char growth), before any test runs. Classified as a RunMat defect,
  request REQ-004 (`results/runmat-testAll/full-nosolvers-a/failures.tsv`).

## MATLAB unchanged (SC-004)

This branch's MATLAB run against the merge base `22d753ccc` (T001: 603 passed, 0 failed, 27 skipped of 630):
identical status for every common test. The only difference is the new `testOptSolverInterface`, skipped in
MATLAB as specified.

## Since this measurement

With the consolidated RunMat build (features 077-080 on `feature/consolidated-cobra-repairs`), start-up passes the
char-growth stop and stops at `strsplit` (REQ-005). Probing beyond it with patched copies outside the source tree:
`cellstr`/`deblank` keep char(0) padding (REQ-019), and every call to a function file on the toolbox's
~1000-folder path costs about 0.45 s (REQ-020). The next measurement follows the next RunMat build.
