# Implementation Receipt

**Feature**: 20261114-195926-greedy-orthogonal-directions: bias `greedyExtremeRayBasis`'s random objectives
toward the part of the nullspace that the held rays do not span
**Run (UTC)**: 20261114T235258Z
**Branch**: 20261114-195926-greedy-orthogonal-directions (from develop `bb0bdafd9`)
**MATLAB**: R2026a Update 3, Linux; gurobi 13.0.3

## Prompt

`/speckit-implement` (no arguments) for the active feature. It executes the Gate 2 approved scope, T001-T018,
through the Spec Kit human loop. The explicit invocation is the Principle VI authorization. T018 commits locally
only. Push and PR need separate confirmation.

## Final response

T001-T018 are done and committed locally on `20261114-195926-greedy-orthogonal-directions`. Nothing was pushed.

**What changed:** `greedyExtremeRayBasis` now biases its random objectives toward the part of the nullspace that
the rays found so far don't span.
- The weight on that part rises linearly with the fraction of rays found.
- This is on by default. `param.orthogonalBias = false` restores the old draws exactly.

**Results on Recon3D (251 rays, 5 seeds, medians):**

| | Bias off | Bias on |
|---|---|---|
| LP solves for the last 26 rays | 81 | 26 (−68%; target was at least −50%) |
| LP solves for a full run | 301 | 251 |
| Wall time for a full run | 32.3 s | 23.5 s |
| Tight budget (`maxNewBasisTime` 0.15 s) | 5 of 5 runs restart, time out and stop at 242-249 rays | 5 of 5 complete; 4 have no restart |
| Worst residual | 1.45e-15 | 1.23e-15 |

- Every ray is non-negative, against a target of 3.95e-13.
- The bias code costs about 3.5% of one LP solve per draw.

**Tests:**
- With the bias off, the result matches the pre-change function bit for bit on a recorded fixture.
- `testGreedyExtremeRayBasis`, `testGreedyExtremeRayBasisResume`, `testCheckNullspaceBasis` and
  `testNullspaceAccuracyTarget` pass.
- The fast-mode suite gives 603 passed, 0 failed and 27 skipped, both before and after.
- `checkcode` reports no new messages.
- RunMat is not verified: its binary doesn't start, because `libhdf5.so.103` is missing.

**Deviations from the plan:**
1. **Zero-objective fallback (you chose "Fix + linear").** The planned mixing alone cut the tail by only 49%.
   - The reason: late in the search, zeroing the covered metabolites removed the whole uniform objective, so the
     vertex the LP returned was arbitrary.
   - When the uniform objective is all zero, the draw now uses the unspanned direction alone.
2. **`testGreedyExtremeRayBasisResume.m` was edited**, although the review listed it as run-only.
   - Its iDopaNeuroC comparison depends on the old random stream, so it now passes `orthogonalBias = false`.
   - It is a 5-line change, and the test still runs; it is not skipped.
3. **`param.testHook.biasSchedule` was kept** as a documented test-only switch, like `.forceTargeted`.

Receipt: `specs/20261114-195926-greedy-orthogonal-directions/agent-runs/20261114T235258Z-greedy-orthogonal-directions/implementation-receipt.md`

## Diff summary

The source and test diff is +263/-2 across 3 tracked files. One new fixture was added, plus the feature's own
research scripts, measurements and this receipt. No file under `findExtremePool.m`, `getNullSpace.m`,
`solveCobraLP.m`, the callers (`moietyRank` etc.), `external/`, `deprecated/` or any submodule changed.

- **`src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m` (+188/-1)**
  - **New parameter**: `param.orthogonalBias` (logical, default `true`). Invalid values raise
    `greedyExtremeRayBasis:invalidParam`.
  - **New status fields**: `status.orthogonalBias` (`'on'`, `'off'` or `'notInitialised'`) and
    `status.nBiasedObjectives`. They are present on every return path, including the early returns.
  - **Draw**: after the existing zeroing of covered metabolites, the objective becomes
    `(1-w)*u/norm(u) + w*h`. Here `h` is a shifted, uniformly random direction in the unspanned subspace, and
    `w` is the fraction of rays found. If `u` is all zero, the objective is `h` alone.
    - The targeted objective after `nfailMax` failures, the restarts and the acceptance rule are unchanged.
  - **New local functions**:
    - `initOrthogonalBias`: an orthonormal basis of the nullspace, gated by `maxElementsForSpectrum`;
    - `heldCoordinates` and `appendHeldCoordinates`;
    - `orthogonalBiasWeight`;
    - `biasedObjective`;
    - `addOrthogonalBiasStatus`.
  - **Diagnostics**: at `printLevel > 1`, one line per accepted ray gives the kind of objective and the weight.
  - **Help text**: entries for the parameter, the test hook and the status fields. A NOTE, "CHANGE OF DEFAULT
    NUMERICAL BEHAVIOUR, November 2026", carries the measured Recon3D effect.
- **`test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m` (+70)**: new sections for:
  - bias off reproducing `greedyBiasOffBaseline.mat` bit for bit;
  - bias on in left and right mode (`'on'`, `nBiasedObjectives > 0`, complete, non-negative, within the
    acceptance target);
  - the `'notInitialised'` gate;
  - invalid input;
  - both fields on an early return.
- **`test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasisResume.m` (+5/-1)**: the iDopaNeuroC
  comparison passes `'orthogonalBias', false` (deviation 2).
- **`test/verifiedTests/analysis/testTopology/greedyBiasOffBaseline.mat` (new, 655 B)**: recorded by
  `research/recordBiasOffBaseline.m` on the unmodified function, using ecoli_core left and right with seeds
  20261114 and 20261115 (5 of 5 rays each, gurobi).
- **Feature directory**:
  - `research/`: `tailBaseline`, `tightBudget`, `recordBiasOffBaseline`, `scheduleChoice`, `benchmarkBias`,
    and the prototypes `protoRetry` and `protoFull`;
  - `measurements/`: `tail-baseline`, `tight-budget`, `schedule-choice`, `benchmark`;
  - `research.md` R1 and R3 are filled in, and `tasks.md` is marked.

## Tests

Each run was a fresh `matlab -batch` process. Logs are under `results/20261114-greedy-orthogonal-directions/`
(gitignored).

- **Feature tests**: `testGreedyExtremeRayBasis` and `testGreedyExtremeRayBasisResume` pass on the final tree
  (`tests/final-T015.log`). `testCheckNullspaceBasis` and `testNullspaceAccuracyTarget` pass (`tests/`, T012).
- **Static checks**: `checkcode greedyExtremeRayBasis.m` gives 2 messages, against 3 before, and none of them is
  new. The test file's single message is at line 941, which is old code.
- **Fast-mode `testAll`** in agent mode, run in two snapshots (`suite/testAll-{pre,post}.txt`):
  - before, `bb0bdafd9`: 603 passed, 0 failed, 27 skipped;
  - after, the edited tree: 603 passed, 0 failed, 27 skipped;
  - the per-test results are identical, and no test went from passing to failing.
- **Benchmark** (`measurements/benchmark.md`): SC-001, SC-002, SC-003, SC-004 and SC-006 pass, as in the table
  above.
- **Not verified**: RunMat (the binary fails on `libhdf5.so.103`) and R2024b (not installed).

## Unresolved issues

- **Ecoli fixture**: the bias-off fixture is small (5 rays per mode). The Recon3D bias-off runs also reproduce
  R1's LP counts exactly (296, 291, 316, 301, 301), but that check is in the benchmark, not in the test suite.
- **T002 timing**: T002 ran at the same time as T011's schedule runs. The load may have shifted where restarts
  begin; T014 re-measured the budget on its own, giving 0.15 s.
- **Test-first order**: the T006 assertions were written before the code, but were not run to show them failing
  first.
- **Large models**: models above `maxElementsForSpectrum` (for example whole-body Harvey) run unbiased
  (`'notInitialised'`). A cheaper orthonormal basis would be a follow-up.
- **Remote branch**: the pushed branch `origin/20261107-133937-r2026a-test-failures` from the closed PR #2725
  still exists.
