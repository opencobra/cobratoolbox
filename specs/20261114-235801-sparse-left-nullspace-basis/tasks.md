---

description: "Task list for the sparsest non-negative left nullspace basis in greedyExtremeRayBasis"
---

# Tasks: Sparsest non-negative left nullspace basis from greedyExtremeRayBasis

**Input**: Design documents from `specs/20261114-235801-sparse-left-nullspace-basis/`

**Prerequisites**: plan.md, spec.md, research.md (R0-R7), data-model.md, contracts/, quickstart.md

**Tests**: the spec requires tests (FR-008, SC-002, SC-004, SC-006). The order is:
1. record the fixtures before any source edit;
2. write the failing assertions;
3. implement;
4. benchmark.

**Organization**:
- **Phase 2, the foundation**: US3 (aim off bit-for-bit) and the param/status skeleton.
- **Phase 3**: US2 (exact on fixtures) and US1 (Harvey), sharing the construction and exchange code.
- **Phase 4**: US4 (diagnostics).

**Working rules for every task**:
- **Edit only**:
  - `src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m`;
  - `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m`;
  - `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasisResume.m` (the pin only);
  - the new `greedySparseFixture.mat`;
  - files under this feature directory.
- Run each check in a fresh `matlab -batch` process.
- Output goes to `results/20261114-sparse-left-nullspace-basis/` (gitignored).
- **Coding**: no `evalc`, no `nargin`, warnings stay visible, no `{}` literals in new toolbox code, no shadowed
  built-ins.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an incomplete task)
- **[Story]**: US1-US4 from spec.md

---

## Phase 1: Setup (baselines before any edit)

- [X] T001 Finish R1: record the prepared-Harvey baseline from `research/harveyBaseline.m`.
  - **Fields**: outcome, rays, `nnz(Zpos)`, largest row, LP solves, wall time, residual.
  - **Where**: `specs/20261114-235801-sparse-left-nullspace-basis/measurements/harvey-baseline.md` and the R1
    table in research.md.
  - **Note**: done in the plan phase: 2,200/2,215, incomplete (`timeBudget`, `sampling`), 112,547 non-zeros, 28,807 s.
- [X] T002 [P] Write `research/recordSparseFixture.m`. It runs `research/exactMinBasis.m` on the ecoli_core
  internal S and saves `S`, `exactWeight` (238), the enumerated supports and the MATLAB/gurobi versions to
  `test/verifiedTests/analysis/testTopology/greedySparseFixture.mat`. Record the run log under `results/`
- [X] T003 [P] Write `research/harveyRawStructural.m`. It builds the raw Harvey 1.04c internal N (the 089 path,
  58,060 x 78,481), caches it under `results/.../cache/`, and runs the current function with `maxTime` 3 h.
  - **Record**: the outcome, `shortfallKind`, rays, weight and time, in `measurements/harvey-raw-baseline.md`.
  - **If the 089 path cannot be reproduced** from this repository and variationalKinetics, record that, and
    mark US1 scenario 2 as not verified. Do not substitute another instance.

---

## Phase 2: Foundational (US3: reproduce the previous behaviour; blocking)

**Goal**: `param.sparseBasis = false` is a guaranteed no-op path.

- [X] T004 [US3] In `testGreedyExtremeRayBasis.m`:
  - set `sparseBasis = false` in the existing bias-off bit-for-bit section, beside `orthogonalBias = false`;
  - add the same pin wherever a test compares with a pre-change reference.
  - In `testGreedyExtremeRayBasisResume.m`, add `'sparseBasis', false` to the iDopaNeuroC comparison that
    already pins `orthogonalBias`.
  - These must pass against the unmodified function, which ignores unknown fields.
- [X] T005 [US3] In `greedyExtremeRayBasis.m`:
  - add `param.sparseBasis` (default `true`; validation `greedyExtremeRayBasis:invalidParam`) and
    `param.sparseExchangeAttempts` (default 10, a non-negative integer);
  - add a local `addSparseBasisStatus` that sets `.sparseBasis`, `.basisNonzeros`, `.maxRowSupport`,
    `.nAnchoredObjectives` and `.nExchanges` on every return path, including the three early returns
    (`'notAttempted'`).
  - No behaviour change yet: T004 must still pass.

**Checkpoint**: the aim-off path is pinned by bit-for-bit tests.

---

## Phase 3: US2 + US1 (the sparse basis, exact where checkable) (P1)

**Goal**: anchored construction and the exchange pass. Every guarantee holds.

- [X] T006 [US2] In `testGreedyExtremeRayBasis.m`, add failing assertions with the default `param`:
  - **ecoli fixture**: load `greedySparseFixture.mat`; for 3 seeds, `nnz(Zpos) == exactWeight`, `'complete'`,
    within `acceptanceTarget`, `Zpos >= 0`, and `status.sparseBasis = 'on'`, with `basisNonzeros` and
    `maxRowSupport` consistent with `Zpos` (SC-002).
  - **Right mode** on a small fixture: the same guarantees.
  - **G1 structural fixture**: still `shortfallKind = 'structural'`.
  - **`initialBasis`**: kept vectors are the leading rows, unchanged.
  - **Invalid input**: `sparseBasis = 'yes'` raises `invalidParam`.
  - **Early return**: has all five fields.
  - **Determinism** (G1): two runs with the same seed give identical `Zpos`.
- [X] T007 [US1] Add the local function `anchoredCandidate(Sop, g, cost, param)` to `greedyExtremeRayBasis.m`.
  - **LP** (R2, R5): `[Sop'; g']`, `b = [0; 1]`, `lb = 0`, `ub = Inf`, minimise `cost`; solved through
    `solveCobraLP` with `param.solverSettings`.
  - **Returns** the untruncated ray (negative entries clipped, as `untruncatedRay`), or empty if not optimal.
  - **Logs** the solver status string at `printLevel > 2`.
- [X] T008 [US1] Add the construction to the search loop in `greedyExtremeRayBasis.m`, at the point where the
  objective is formed (data-model transitions 1-4):
  - **Phase A**: the anchor order is drawn once; unreachable anchors are marked; the pool takes the sparsest
    first.
  - **Phase B**: `phaseBAnchor`, a random vector projected off the held span by a sparse least-squares solve,
    then the opposite sign.
  - **Acceptance and rank test** are unchanged for pooled candidates whose anchor became covered.
  - **Fallback** to the existing random or targeted path on an accuracy rejection, or when phase B is
    infeasible in both signs.
  - **Restarts**: the pool and `covered` are rebuilt from the kept vectors on restart.
  - **`compareSolvers`**: the same anchored LP for each solver.
  - **Counters**: `nLPSolves` and `nAnchoredObjectives` count every anchored solve.
- [X] T009 [US1] Add the local function `sparseExchange` (R3) to `greedyExtremeRayBasis.m`, called once after the
  search loop:
  - **Rays visited**: those above the threshold, in decreasing support; kept supplied vectors are skipped.
  - **Attempts**: `sparseExchangeAttempts` penalised anchored LPs per ray.
  - **Replacement**: when the candidate is sparser, meets the target and keeps full rank.
  - **Stop**: at `maxTime`, giving `'cutShort'`.
  - **Checkpoint**: updated with the exchanged basis.
  - **Final verification**: the existing block, unchanged, then runs on the exchanged basis.
- [X] T010 [US1] Choose the pool size and the exchange threshold (R2 open item, R3 defaults).
  - **Variants**: pool sizes {1, 10, 20, d/10} with the exchange on; 5 seeds on Recon3D and 3 on ecoli.
  - **Script**: `research/chooseSparseDefaults.m`; results in `measurements/sparse-defaults.md`.
  - **Rule**: the exact minimum on ecoli in 3 of 3 seeds, then the lowest median Recon3D weight with a median
    time at most 2x the aim-off time.
  - Fix the winners in code and update research.md.
  - **If no variant meets both**, stop and bring options to the maintainer.
- [X] T011 [US2] Run T004 and T006, plus `testGreedyExtremeRayBasisResume`, `testCheckNullspaceBasis` and
  `testNullspaceAccuracyTarget`. Save the logs to `results/20261114-sparse-left-nullspace-basis/tests/` (SC-002,
  SC-003, SC-004, SC-006)

**Checkpoint**: the sparse basis works and the guarantees hold.

---

## Phase 4: US4 (diagnostics) (P2)

- [X] T012 [US4] In `greedyExtremeRayBasis.m`:
  - **Printing**: at `printLevel > 1`, print one line per exchange (ray, support before and after) and one
    summary line (weight, largest row, anchored LP solves).
  - **Help text**:
    - OPTIONAL INPUT entries for `sparseBasis` and `sparseExchangeAttempts`;
    - OUTPUTS entries for the five status fields;
    - a NOTE, "CHANGE OF DEFAULT NUMERICAL BEHAVIOUR, November 2026, feature
      20261114-235801-sparse-left-nullspace-basis", with the measured Recon3D and Harvey effect (FR-007).
  - The numbers are filled after T013. (Recon3D and ecoli numbers in; Harvey numbers follow T013.)

---

## Phase 5: Polish and benchmark

- [ ] T013 Write `research/benchmarkSparse.m` and run it (quickstart 4-5):
  - **Recon3D**: 5 seeds, aim off and on.
  - **Prepared Harvey**: aim on, with seeds as wall time allows (at least 1), against T001.
  - **Raw Harvey**: aim on, `maxTime` 3 h, against T003.
  - **Record** in `measurements/benchmark.md`: the weight, largest row, LP solves, wall time, residual,
    non-negativity, outcome and `shortfallKind` (SC-001, SC-003, SC-005, SC-007).
  - **If a criterion fails**, stop and report options; do not tune silently.
- [X] T014 [P] Run `checkcode` on the two edited test files and the function (no new messages). Run the
  `matlab-core:matlab-review-code` checklist on the diff. Check RunMat if a binary starts; otherwise record it as
  not verified
- [X] T015 Run the fast-mode `test/testAll.m` on the edited code and compare with develop `7c037df16`. List every
  test that passed before and fails after (expected: none; callers such as moietyRank now get sparser bases).
- [X] T016 Write the implementation receipt at
  `specs/20261114-235801-sparse-left-nullspace-basis/agent-runs/<UTC-timestamp>-sparse-left-nullspace-basis/implementation-receipt.md`
  with the constitution's sections, and point `human-loop.md` at it
- [X] T017 Commit locally on the feature branch. Push or PR only with the maintainer's explicit confirmation

---

## Dependencies & Execution Order

- **Phase 1** comes before any source edit.
  - T001 is already running (plan phase).
  - T002 and T003 are independent of each other.
- **Phase 2**: T004 comes before T005.
- **Phase 3**:
  - T006 comes before T007-T009;
  - T007, T008 and T009 run in order (one file);
  - T010 needs T009, and T011 needs T010.
- **Phase 4**: T012 after T010. Its numbers are filled after T013.
- **Phase 5**:
  - T013 after T012;
  - T014 at any time after T009;
  - T015 after T013;
  - T016 after T015;
  - T017 last.

## Parallel Opportunities

- T002 and T003 run while T001 finishes.
- T014 runs while T013's Harvey runs.
- The Harvey runs (T001, T003, T013) are hours long. Run them one at a time, with nothing else heavy alongside,
  so that the 8 h budget (SC-005) and the Recon3D time ratio are fair.

## Implementation Strategy

1. **MVP**: Phases 1-3.
   - The ecoli exact minimum, bit-for-bit with the aim off, and the guarantees are all tested.
   - Recon3D shows the weight cut.
2. **Then**: diagnostics and help, the Harvey benchmark that proves SC-001 and SC-005 (complete within 8 h), and the receipt.
3. **If Harvey misses SC-001 or SC-005**, bring options to the maintainer:
   - a time-cut exchange;
   - a larger exchange budget;
   - a longer budget.
