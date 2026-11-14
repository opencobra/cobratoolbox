---

description: "Task list for orthogonally biased random directions in greedyExtremeRayBasis"
---

# Tasks: Orthogonally biased random directions in greedyExtremeRayBasis

**Input**: Design documents from `specs/20261114-195926-greedy-orthogonal-directions/`

**Prerequisites**: plan.md, spec.md, research.md (R0-R7), data-model.md, contracts/, quickstart.md

**Tests**: the spec requires tests (FR-009, SC-004, SC-005). The order is: record the fixture before any
source edit, write the failing assertions, implement, then run the benchmark.

**Organization**: by user story: US3 (bit-for-bit off) is foundational for the others, then US1+US2 (the bias
and its guarantees), then US4 (diagnostics).

**Working rules for every task**:
- Edit only `src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m`,
  `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m`, the new fixture beside it, and files
  under this feature directory.
- Run each check in a fresh `matlab -batch` process.
- Output goes to `results/20261114-greedy-orthogonal-directions/` (gitignored).
- No `evalc`, no `nargin`, warnings stay visible, and no `{}` literals in new code.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an incomplete task)
- **[Story]**: US1-US4 from spec.md

---

## Phase 1: Setup (baselines before any edit)

- [ ] T001 Copy the plan-phase script to `specs/20261114-195926-greedy-orthogonal-directions/research/tailBaseline.m`. Record the R1 result, the Recon3D full and tail runs for 5 seeds on the unmodified function, in `specs/20261114-195926-greedy-orthogonal-directions/measurements/tail-baseline.md`, and fill research.md R1
- [ ] T002 Find the tight budget for SC-002: on the unmodified function, run Recon3D with decreasing `maxNewBasisTime` (5 seeds each) until the unbiased search restarts in at least 3 of 5 seeds. Record the value and the restart counts in `specs/20261114-195926-greedy-orthogonal-directions/measurements/tight-budget.md`
- [ ] T003 Write `specs/20261114-195926-greedy-orthogonal-directions/research/recordBiasOffBaseline.m`, modelled on `specs/20261025-235131-greedy-initial-basis/baselineRecord.m`. It runs the unmodified function with a fixed seed on (a) the ecoli_core left nullspace and (b) a right-mode fixture, and saves `Zpos`, `raysFound` and `nLPSolves` to `test/verifiedTests/analysis/testTopology/greedyBiasOffBaseline.mat`. Run it before any edit to `greedyExtremeRayBasis.m`

---

## Phase 2: Foundational (US3 - reproduce the previous behaviour; P2 but blocking)

**Goal**: `param.orthogonalBias = false` is a guaranteed no-op path.

- [ ] T004 [US3] In `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m`, add a section that loads `greedyBiasOffBaseline.mat`, reruns both fixtures with the same seed and `param.orthogonalBias = false`, and asserts `isequal` on `Zpos`, `raysFound` and `nLPSolves` (SC-004). It must pass against the unmodified function, because the unknown field is ignored
- [ ] T005 [US3] In `src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m`, add the `param.orthogonalBias` default (`true`) and validation (`greedyExtremeRayBasis:invalidParam`), and the `status.orthogonalBias` and `status.nBiasedObjectives` fields on every return path, including the early returns (contract). Do not change the draw yet; T004 must still pass

**Checkpoint**: the bias-off path is pinned by a bit-for-bit test.

---

## Phase 3: US1 + US2 - biased draw with unchanged guarantees (P1)

**Goal**: late-stage draws favour the unspanned subspace; every guarantee holds.

**Independent Test**: the four existing tests pass with the bias on, and `nBiasedObjectives > 0` on multi-ray
fixtures.

- [ ] T006 [US1] In `testGreedyExtremeRayBasis.m`, add failing assertions with the bias on (the default):
  - on ecoli_core and iDopaNeuroC: `status.orthogonalBias = 'on'`, `nBiasedObjectives > 0`, every row of `Zpos` within `acceptanceTarget`, `Zpos >= 0`, and the outcome `'complete'`;
  - in right mode, the same;
  - G1 still gives `shortfallKind = 'structural'`;
  - with `maxElementsForSpectrum` below `nVar*d`, `'notInitialised'` and `nBiasedObjectives = 0`
- [ ] T007 [US1] Add the local function `initOrthogonalBias` to `greedyExtremeRayBasis.m`. It returns `Q` (an orthonormal basis of `range(Z')`) or the `'notInitialised'` verdict from the size gate, and is called once after `getNullSpace` (research R2, data-model)
- [ ] T008 [US1] Maintain `C`, the held-ray coordinates, in `greedyExtremeRayBasis.m`:
  - initialise it from `keptBasis*Q`;
  - append one row (local `appendHeldCoordinates`) wherever a ray is accepted;
  - rebuild it from the kept vectors on restart
- [ ] T009 [US1] Add the local function `biasedObjective(u, Q, C, beta)` to `greedyExtremeRayBasis.m`:
  - draw `r = randn(d,1)` and project it off the thin-QR basis of `C'`;
  - form `g = Q*u_perp`;
  - return `(1-beta)*u/norm(u) + beta*objectiveFromDirection(g)`;
  - fall back to `u` when `g` or the shift is degenerate (spec edge cases)
- [ ] T010 [US1] Wire the draw in `greedyExtremeRayBasis.m` at the current `obj = rand(nVar,1)` block:
  - after the existing zeroing of covered metabolites, if the bias is on and `beta > 0`, replace `obj` with `biasedObjective(...)` and increment `nBiasedObjectives`;
  - the targeted-objective block that follows stays unchanged and still overrides `obj` on a stall (R4);
  - the biased `obj` is formed before `solveCandidate`, so with `param.compareSolvers` every solver in the pair receives the same objective (spec edge case; analyze G1);
  - if `testHook.biasSchedule` is kept after T011, document it in the help text like `.forceTargeted` (analyze C1)
- [ ] T011 [US1] Choose the `beta` schedule (research R3). Run the tail benchmark (T001 method) with `beta = f`, `f^2` and a step at `f >= 0.9`, 5 seeds each, through a temporary `param.testHook.biasSchedule`, which is removed or kept test-only as documented. Record the results in `measurements/schedule-choice.md`, fix the winner in code, and update research.md R3
- [ ] T012 [US2] Run T004 and T006 plus `testGreedyExtremeRayBasisResume`, `testCheckNullspaceBasis` and `testNullspaceAccuracyTarget`, and save the logs to `results/20261114-greedy-orthogonal-directions/tests/` (SC-003, SC-005)

**Checkpoint**: the bias works and the guarantees hold.

---

## Phase 4: US4 - diagnostics (P3)

- [ ] T013 [US4] At `printLevel > 1` in `greedyExtremeRayBasis.m`, print one line per accepted ray with `beta` and whether the objective was biased. Write the help text:
  - an OPTIONAL INPUT entry for `param.orthogonalBias`;
  - OUTPUTS entries for `status.orthogonalBias` and `status.nBiasedObjectives`;
  - a NOTE, "CHANGE OF DEFAULT NUMERICAL BEHAVIOUR, November 2026, feature 20261114-195926-greedy-orthogonal-directions", with the measured Recon3D effect (FR-008)

---

## Phase 5: Polish and benchmark

- [ ] T014 Write `specs/20261114-195926-greedy-orthogonal-directions/research/benchmarkBias.m` and run it on Recon3D for 5 seeds:
  - full and tail runs with the bias off and on;
  - the tight-budget runs at the T002 value;
  - the per-draw overhead against the mean LP time;
  - accuracy and non-negativity checks.

  Record the medians and spread in `measurements/benchmark.md` (SC-001, SC-002, SC-003, SC-006). If a criterion fails, stop and report options; do not tune silently
- [ ] T015 [P] Run `checkcode` on `greedyExtremeRayBasis.m` and `testGreedyExtremeRayBasis.m`: no new messages. Run the `matlab-core:matlab-review-code` checklist on the diff. Check RunMat if a binary starts (the one installed fails on `libhdf5.so.103`; if so, record it as not verified)
- [ ] T016 Run the fast-mode `test/testAll.m` on the edited code and compare with the develop baseline (`bb0bdafd9`). List every test that passed before and fails after (expected: none)
- [ ] T017 Write the implementation receipt at `specs/20261114-195926-greedy-orthogonal-directions/agent-runs/<UTC-timestamp>-greedy-orthogonal-directions/implementation-receipt.md` with the constitution's sections, and point `human-loop.md` at it
- [ ] T018 Commit locally on the feature branch. Push or PR only with the maintainer's explicit confirmation

---

## Dependencies & Execution Order

- **Phase 1** comes before any source edit. T003 must run on the unmodified function. T001 and T002 can run in the background while T003 is written.
- **Phase 2**: T004 comes before T005.
- **Phase 3**:
  - T006 comes before T007-T010.
  - T007, T008, T009 and T010 run in order (one file).
  - T011 needs T010, and T012 needs T011.
- **Phase 4**: T013 after T011, because the help text quotes measured numbers after T014. Final help numbers are filled after T014.
- **Phase 5**:
  - T014 after T013;
  - T015 at any time after T010;
  - T016 after T014;
  - T017 after T016;
  - T018 last.

## Parallel Opportunities

- T001 and T002 run in the background while T003 is written.
- T015 can run while T014's benchmark runs.

## Implementation Strategy

1. **MVP**: Phases 1-3. The bias is on by default, all guarantees are tested, and bias-off is bit-for-bit.
2. **Then**: diagnostics and help (Phase 4), the benchmark that proves SC-001/002/006, and the receipt.
3. If the benchmark misses SC-001 or SC-002, bring options to the maintainer: another schedule, earlier
   targeting, or a revised criterion.
