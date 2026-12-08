# Implementation Receipt

**Feature**: 20261114-235801-sparse-left-nullspace-basis: make `greedyExtremeRayBasis` aim for the sparsest
non-negative left nullspace basis, tested on Harvey
**Run (UTC)**: 20261115T173550Z
**Branch**: 20261114-235801-sparse-left-nullspace-basis (from develop `7c037df16`)
**MATLAB**: R2026a, Linux; gurobi 13.0.3

## Prompt

`/speckit-implement` (no arguments) for the active feature. It executes the Gate 2 approved scope, T001-T017,
through the Spec Kit human loop. Later in the run the user said "merge all to devel", which takes the place of the
Gate 3 decision. The merge is local only; push needs separate confirmation.

## Final response

The sparse-basis feature is committed on its branch and merged into local `develop`. Nothing was pushed.

**What changed:** `greedyExtremeRayBasis` now aims for the sparsest non-negative basis (`param.sparseBasis`, on by
default).
- Each LP is anchored on an uncovered, reachable metabolite (then on a direction orthogonal to the held span), and
  the sparsest candidate is accepted first.
- An exchange pass then swaps the largest rays for sparser ones while the basis keeps full rank.
- `sparseBasis = false` reproduces the old results bit for bit.

**Results:**
- **ecoli_core fixture:** 241-242 non-zeros on 3 seeds (exact minimum 238; aim off 244-255).
- **Recon3D, 5 seeds:** median weight 34,569 against 41,781 with the aim off (-17%), at 1.7x the wall time. All
  complete, accurate and non-negative.
- **Prepared Harvey with the aim on:** still running at the merge (8 h budget), so SC-001 and SC-005 are not yet
  verified.
- **Raw Harvey with the aim on:** not yet run.

**Tests:** the four greedy and nullspace tests pass; the fast-mode suite is identical before and after (602
passed, 1 failed, 27 skipped). The one failure was a snapshot artefact, now fixed by giving
`testGreedyExtremeRayBasisResume` a local fixture.

## Diff summary

Source and tests (+700/-120 approximately):
- `src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m`: `sparseBasis` and
  `sparseExchangeAttempts`; anchored construction (phases A and B, pool size 1); the exchange pass, capped at
  max(10, ceil(nullity/20)) rays above median+1; a reachability LP; five new `status` fields on every return path;
  help entries and the CHANGE OF DEFAULT NUMERICAL BEHAVIOUR note (Recon3D and ecoli numbers; Harvey numbers pending).
- `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m`: pins `sparseBasis = false` in the
  bit-for-bit, bias-on and stub sections; a new SC-002 section (3 seeds, determinism, right mode, G1 structural,
  `initialBasis`, the aim off, invalid input, early return).
- `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasisResume.m`: the `sparseBasis = false` pin; the
  iDopaNeuroC reference now loads from the test folder.
- New fixtures: `greedySparseFixture.mat` (ecoli_core S, exact weight 238), `greedyIDopaNeuroCLeftBaseline.mat`
  (a byte-identical copy of the 20261025 spec baseline).
- Feature directory: research scripts, measurements (Harvey baselines, sparse defaults), and revisions to spec,
  quickstart, research and tasks.

No read-only file changed (findExtremePool, getNullSpace, solveCobraLP, getRankLUSOL, callers, the cardinality
tools, testCheckNullspaceBasis, testNullspaceAccuracyTarget, external/, deprecated/, submodules).

## Tests

- `testGreedyExtremeRayBasis`, `testGreedyExtremeRayBasisResume`, `testCheckNullspaceBasis`,
  `testNullspaceAccuracyTarget`: passed (`results/20261114-sparse-left-nullspace-basis/tests/`). The Resume test
  was rerun after its fixture moved: passed, with the iDopaNeuroC comparison not skipped.
- Fast-mode `testAll`, develop `7c037df16` against the feature tree: per-test status identical, 602/1/27. The
  failure in both is the Resume test's `specs/` baseline being absent from the snapshot copies.
- `checkcode`: no new messages in the function or either test.
- RunMat: not verified (`libhdf5.so.103` is missing).

## Unresolved issues

1. **T013 Harvey is incomplete at the merge.**
   - Prepared Harvey with the aim on (`benchmarkSparse('harvey', 20261115, 28800)`) started 2026-11-15T12:09Z (not 17:10 as first written), and
     overlaps a few minutes of the Resume test rerun. Outcome (recorded after the merge, measurements/benchmark.md):
     killed by an unknown SIGTERM at 25,163 s at 2,213/2,215 rays, basis 448,093 non-zeros, about 4x the
     baseline; the maintainer chose to set the default off and fix in a follow-up.
   - Raw Harvey with the aim on (3 h, US1 scenario 2) is still to run.
   - SC-001, SC-005 and the Harvey part of FR-007's help note are to be recorded in `measurements/benchmark.md`
     and the help text after these runs, as a follow-up commit.
2. **Deviations:**
   - Pool size 1 and SC-002/FR-002 relaxed to "lighter than the aim off and within 2% of the minimum" (user's T010
     choice).
   - The bias-on and stub test sections are pinned to `sparseBasis = false`: anchored LPs replace the draws the
     bias acts on, and the stubs script `findExtremePool`, which the aim bypasses.
   - A reachability LP was added before the search.
   - The Resume test's fixture moved to the test folder (user's request, outside the approved file list).
3. **Timing caveat:** the Recon3D timings were taken while the raw-Harvey run shared the machine.
