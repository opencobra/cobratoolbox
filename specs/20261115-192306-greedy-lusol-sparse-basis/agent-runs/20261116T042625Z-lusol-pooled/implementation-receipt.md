# Implementation receipt: 20261115-192306-greedy-lusol-sparse-basis

## Prompt

`/speckit-implement` (no arguments), after Gate 2 "Approve all (Recommended)": T001–T024, margins of 31,750
(Recon3T) and 238 (ecoli_core). User directions given earlier in the run:
- "go ahead and implement g, and add the option to do it via MILP if that can compute the global minimum - I guess
  that approach is slower?"
- "dont include MILP by default, only if explictly requested"
- "in any case it should start with a basis from LUSOL"
- "unless LUSOL is not available"
- "having better sparsity is more important than if it takes a little longer to computer"

## Final response

Implementation of feature 20261115-192306-greedy-lusol-sparse-basis is complete: T001–T024 on branch
`20261115-192306-greedy-lusol-sparse-basis`.

**What changed in `greedyExtremeRayBasis`**
- **Starts from the LUSOL nullspace basis.** Its sign-definite columns are exact extreme rays and are kept first:
  220 of 236 on Recon3T fullRankFR, 6 of 11 on ecoli_core. Without LUSOL there is one
  `greedyExtremeRayBasis:noLUSOL` warning naming `computer('arch')`, and the search runs alone.
- **Default `remainingDirections = 'pooled'`.** Pooled anchored LPs in the LUSOL coordinates, with the matroid
  greedy rule applied over the whole pool; pool size 20.
- **Opt-in `remainingDirections = 'milp'`.** MILP exchanges with tolerances 1e-9 and gap 0. Every candidate is
  verified exactly on its support. When the exchange finishes, it certifies a global minimum.
- **`sparseBasis` now defaults to false.** `lusolSeed = false, remainingDirections = 'search', sparseBasis = true`
  reproduces the previous release bit for bit.

**Benchmark (5 seeds, gurobi)**

| Recon3T fullRankFR | Median nnz | Median time |
|---|---|---|
| Search alone | 32,131 | 24.2 s |
| Previous release | 35,658 | 38.5 s |
| **New default** | **31,700** (31,700–31,703) | **9.1 s** |

- ecoli_core: 238, the exact minimum, on 5 of 5 seeds.
- SC-001, SC-002 and SC-003 are met.
- MILP mode: ecoli_core certified in 2 s. On Recon3T a 2 h budget gave 31,677 after one exchange, without
  completing the certificate.

**Tests**
- `testGreedyExtremeRayBasis`, `testGreedyExtremeRayBasisResume`, `testCheckNullspaceBasis` and
  `testNullspaceAccuracyTarget` pass in fresh `matlab -batch` runs.
- Fast suite before and after: 598 passed, 4 failed, 28 skipped in both, and no test changes status. The 4
  failures already exist on develop.
- Line coverage of `greedyExtremeRayBasis` is 93.1%, and every unexecuted line is documented in the test header.

**Deviations from the plan**
- Pool size 20, not 10: it is exact on ecoli_core for 10 of 10 seeds.
- Added an anchor stage on private rows before random directions. Random directions alone gave 33–36k on Recon3T.
- The MILP exchange also covers the seed rays, which a true certificate needs, with a support cut.
- The seed is skipped when `maxTime` is already exhausted.
- Bit-for-bit reproduction of Recon3T is not asserted in the test, because gurobi's vertices depend on CPU load; the
  benchmark records it instead.

**Unresolved**
- Harvey is not benchmarked.
- The MILP certificate is impractical at Recon3T scale.
- `testAll` inside a worktree needs the submodules, so the main clone was overlaid.
- Pre-existing coverage gaps are listed in the test header.
- The `checkModelProperties` fix is still uncommitted in its own worktree.

## Diff summary

- `src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m`:
  - new params: `lusolSeed`, `remainingDirections`, `remainingPoolSize`, `milpTimeLimit`, and the test hooks
    `lusolUnavailable` and `noPoolGreedy`;
  - `sparseBasis` default changed to false;
  - LUSOL availability check, with the `noLUSOL` warning and the `null(full(S'))` fallback;
  - seed and pooled completion after the supplied-basis partition, judged by `partitionCandidates`;
  - `t1` now starts at the seed;
  - MILP exchange before the final verification, with the MILP solver nominated and restored;
  - `nLPSolves` includes the pooled LPs;
  - the kept-vector verification guard is restricted to the caller's vectors;
  - "Hit fraction" is printed only when the search tried candidates;
  - local functions `emptyLusolInfo`, `addLusolStatus`, `lusolCoordinates`, `lusolSeedRows`,
    `partitionCandidates`, `pooledCompletion` (with nested `anchored`, `raisesRank` and `extend`), `milpExchange`
    and `verifiedOnSupport`;
  - help text: a CHANGE OF DEFAULT NUMERICAL BEHAVIOUR note, the new params and the new status fields.
- `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m`:
  - the earlier sections run with `withPreviousDefaults`;
  - new sections: LUSOL seed, LUSOL unavailable, reproduction (ecoli_core), precedence and right mode, pooled
    completion, MILP exchange, edge cases, and parameter validation;
  - header: tier, coverage exemptions at the current line numbers, and authors.
- `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasisResume.m`: the iDopaNeuroC bit-for-bit call
  sets `lusolSeed = false, remainingDirections = 'search'`.
- New fixtures: `greedyRecon3TfullRankFR.mat` (N and provenance, 0.07 MB) and `greedyReproductionReference.mat`
  (ecoli_core P and D references, 0.002 MB).
- `specs/20261115-192306-greedy-lusol-sparse-basis/`:
  - `measurements/`: benchmark, coverage and test-suite runners, logs, CSVs and `benchmark.md`;
  - `research/recordRecon3TFixture.m`;
  - updated plan, contract, tasks, checklist, human-loop and implementation-review.

## Tests

| Check | Command | Result |
|---|---|---|
| testGreedyExtremeRayBasis | `measurements/coverageGreedy.m` (runs the test under CodeCoveragePlugin), fresh `matlab -batch` | passed; 1,270 of 1,364 executable lines run (93.1%), all 94 others documented |
| testGreedyExtremeRayBasisResume | `measurements/runOneTest.m` | passed (8.6 s) |
| testCheckNullspaceBasis, testNullspaceAccuracyTarget | `runOneTest.m` | passed |
| Fast suite before (develop 1cf14bd32) and after | `measurements/runTestAllOverlay.m` | 598 / 4 / 28 for both; identical per-test status |
| Benchmark | `measurements/benchmark.m` | SC-001, SC-002, SC-003 met (`benchmark.md`) |
| Static check | `checkcode` | no new message; no `evalc`/`nargin` in the source |

## Unresolved issues

- Harvey is not benchmarked. The fill of the LUSOL `Z` there is unknown; `maxTime` and the fallback to the search
  bound the risk.
- The MILP certificate is not practical at Recon3T scale: 62 MILPs in 2 h, about 2 min each, did not complete a
  pass.
- Bit-for-bit reproduction on Recon3T held in isolated runs and in the benchmark (32,518 and 31,699 match the
  reference), but differed once when run beside the test suite, because gurobi vertices depend on CPU load. It is
  not asserted in the test.
- `runTestAll` inside a git worktree fails about 170 tests because the worktree's submodules are not initialised;
  `runTestAllOverlay` (overlaid on the main clone) is the valid comparison.
- Pre-existing coverage gaps from features 20261114-195926 and 20261114-235801 are documented in the test header and
  left for a follow-up.

## Other information

Constitution VI: the implementation was invoked by `/speckit-implement` after Gate 2 approval.
