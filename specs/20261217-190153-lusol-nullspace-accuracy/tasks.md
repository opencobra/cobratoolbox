# Tasks: Accurate LUSOL nullspace

**Input**: spec.md, plan.md, research.md, data-model.md, contracts/getNullSpace.md, quickstart.md in `specs/20261217-190153-lusol-nullspace-accuracy/`

**Tests**: requested (spec Traceability; maintainer: tests first, red before the fix).

## Format: `[ID] [P?] [Story] Description`

- [P]: can run in parallel (different files, no dependency on unfinished tasks).
- Paths are relative to the repository root. Feature folder: `specs/20261217-190153-lusol-nullspace-accuracy/` (FD).

## Phase 1: Setup

- [X] T001 Record the pre-change baseline: run testNullspace, testNullspaceLUSOLapply2Modes, testNullSpaceOperator, testNullSpaceOperatorApply, testGetRankLUSOL, testCheckNullspaceBasis, testNullspaceAccuracyTarget, testGreedyExtremeRayBasis (under `test/verifiedTests/analysis/`) and note pass/fail and wall time of each in FD/baseline.md

## Phase 2: Foundational

- [X] T002 Probe whether a tiny initial storage (`lusol_obj` option `nzinit` = 1, 10, 100) reproduces a corrupt column on `test/verifiedTests/analysis/testNullspace/modelLargeA.mat` and record the result in FD/research.md §R6 (decides whether T004's storage-defect case asserts a repair or is recorded as not reproducible)
- [X] T003 Confirm MATLAB coding standards for the touched files (constitution VII: no evalc, warnings visible at printLevel 0, no nargin, ME.stack kept, headers per VII-E) and note them as review points in FD/human-loop.md

## Phase 3: User Story 1 + User Story 2 - Accurate nullspace, never silently inaccurate (P1) 🎯 MVP

**Goal**: getNullSpace returns an exact basis on large models and reports or refuses an inaccurate one.

**Independent Test**: `testGetNullSpace.m` passes; Harvey reproducibility check gives 2,218 columns, residual ≤ 1e-12.

### Tests (write first, must fail before T006–T007)

- [X] T004 [US1] [US2] Write `test/verifiedTests/analysis/testNullspace/testGetNullSpace.m` (one test file per function, `prepareTest('needsUnix', true)`), asserting on modelLargeA: (a) third output `residual` exists and is ≤ 1e-12, Z and rankS equal the two-output call; (b) `param.tol = 0` raises warning `getNullSpace:inaccurate` (captured with `lastwarn`, not evalc) and returns a basis; (c) `param.onInaccurate = 'error'` with `tol = 0` raises error `getNullSpace:inaccurate`; (d) zero-nullity input returns empty Z and residual 0; (e) per T002, a tiny `param.nzinit` is repaired by the retries (residual ≤ 1e-12) or the case is skipped with the reason printed
- [X] T005 [US1] Run T004 on the unchanged code and record that it fails (red) in FD/baseline.md

### Implementation

- [X] T006 [US1] In `src/analysis/subspaces/nullspace/nullSpaceOperator.m`: add optional fourth input `lusolOptions` (a `lusol_obj.luset()` struct, fields override defaults; checked with `exist(...,'var')`); on glnxa64/maci64 set `nzinit = min(5e8, max(1e7, 20*nnz(A)))` unless overridden (implemented as `max(1e5, 5*nnz(A))`, research R7), pass options to `lusol_obj(A', options)`; update the header (new input, storage rule, provenance line) — research §R2
- [X] T007 [US1] [US2] In `src/analysis/subspaces/nullspace/getNullSpace.m`: add optional third input `param` (`tol` 1e-9, `onInaccurate` 'warning'|'error', `nzinit`) and third output `residual` (max over columns of max|S·z|/max|z|, 0 if empty); on the LUSOL path run the attempt sequence of data-model.md (default storage rule → storage ×10 capped at 5e8 → `pivot` 'TRP', `Ltol1` 1.5), stop at the first within `tol`, else keep the smallest-residual basis and `warning('getNullSpace:inaccurate', ...)` or `error(...)` naming residual and tolerance; on the Windows/other paths compute and report the residual the same way with no retries; keep the printLevel>0 print; update the header — contracts/getNullSpace.md (depends on T006)
- [X] T008 [US1] Run T004 (green) and the baseline tests of T001; all must pass unchanged; record results and times (SC-003, SC-006) in FD/baseline.md
- [X] T009 [P] [US1] Write documented reproducibility check FD/reproduceHarveyNullspace.m (loads `harveyNL.mat` from `SPC_SCRATCH`, calls `[Z, r, res] = getNullSpace(N', 0)`, prints columns, residual, time) and FD/reproduceHarveyNullspace-expected.md (expected: 2,218 columns, residual ≤ 1e-12, no warning; reason automation is deferred: data outside the repository)
- [X] T010 [US1] Run T009 and record the output in FD/reproduceHarveyNullspace-expected.md (SC-001)

## Phase 4: User Story 3 - Greedy gets an accurate basis (P2)

**Goal**: greedyExtremeRayBasis on Harvey no longer falls back because of Z.

**Independent Test**: documented run reports `remainingDirections = 'pooled'`, outcome complete.

- [X] T011 [P] [US3] Write FD/reproduceHarveyGreedy.m (greedyExtremeRayBasis on Harvey's N with the 2,207 held rays as `initialBasis`, as `runHarveyGreedyFixedZ.m` in feature 20261217-001148 but with no shadow path) and FD/reproduceHarveyGreedy-expected.md (expected from the shadow run: `remainingDirections = pooled`, 11 rays from the pooled completion, 2,218 of 2,218, outcome complete, ≈150 s, max |B·N| ≈ 6e-15)
- [X] T012 [US3] Run T011 with the fixed source and record the output (SC-005)

## Phase 5: User Story 4 - Same pattern elsewhere (P3)

- [X] T013 [US4] In `src/analysis/subspaces/rank/getRankLUSOL.m`: apply the same storage rule to `lusol_obj(A)` (options struct with `nzinit`), header note; no other change (FR-006)
- [X] T014 [US4] Run `test/verifiedTests/analysis/testRank/testGetRankLUSOL.m`; ranks unchanged (US4-2)
- [X] T015 [P] [US4] Re-run the call-site audit (`grep -rn "lusol_obj(\|lusolFactor(" src --include=*.m`) and update FD/research.md §R5 with the final state (FR-007)

## Phase 6: Polish

- [X] T016 Run the MATLAB code checker on the three edited source files and the new test; fix findings in scope
- [X] T017 Update `test/known-defects.md` if any pre-existing failure was seen in T001 (Principle III-Defects), else note none
- [X] T018 Write the implementation receipt at `FD/agent-runs/<UTC-timestamp>-lusol-nullspace-accuracy/implementation-receipt.md` (Prompt, Final response, Diff summary, Tests, Unresolved issues) and point FD/human-loop.md at it

## Phase 7: User Story 5 - Defects fixed, test quick (P2, amendment 2026-12-17)

- [X] T019 [US5] Correct FD/baseline.md and the receipt of run 20261217T220120Z: testGetRankLUSOL and testNullSpaceOperator are quarantined and assert nothing (not "ranks asserted unchanged")
- [X] T020 [P] [US5] Rewrite `test/verifiedTests/analysis/testSubspaces/testNullSpaceOperator.m` without the quarantine: scale 0 and 1 on `sparse([1 -1 0 0; 0 1 -1 0])` give rank 2 and max|S·W| ≤ 1e-12 via nullSpaceOperatorApply; `lusolOptions` struct('pivot','TRP','Ltol1',1.5) gives the same rank
- [X] T021 [P] [US5] Rewrite `test/verifiedTests/analysis/testRank/testGetRankLUSOL.m` without the quarantine: for `[0 1 2; 0 2 5]` and `[1 0 2; 2 0 5; 1 0 1]` rank 2, q a permutation of 1:3, rank(A(:,q(1:rankA))) = rankA, zero column last; for a matrix without zero columns, q a permutation and independent columns as before
- [X] T022 [US5] Run T020 and T021 on the current source; record that they fail (red) in FD/baseline.md
- [X] T023 [US5] In `src/analysis/subspaces/nullspace/nullSpaceOperator.m`: scale 0 branch (`A = S; Cinv = speye(n)`), 32-bit `r = options.Rank`, drop unused variables; header note under NOTE
- [X] T024 [US5] In `src/analysis/subspaces/rank/getRankLUSOL.m`: map q back to A's columns (plan amendment), drop unused `mlt, nlt`, `L`, `U`; header note
- [X] T025 [US5] In `test/verifiedTests/analysis/testNullspace/testGetNullSpace.m`: run cases (b) and (c) on the E. coli core S; keep (a), (d), (e)
- [X] T026 [US5] Remove the two entries from `test/known-defects.md` (summary rows and details)
- [X] T027 [US5] Run all nine tests of T008 plus T020/T021 (green); testGetNullSpace < 5 s (SC-008); record in FD/baseline.md
- [X] T028 [US5] Re-run the code checker on the five touched files (SC-009) and reproduceHarveyNullspace.m (SC-001 unchanged)
- [X] T029 [US5] Write the implementation receipt of this run under FD/agent-runs/ and point FD/human-loop.md at it

## Dependencies

- T001 → T005, T008. T002 → T004(e). T004 → T005 → T006 → T007 → T008.
- T009 after T007; T010 after T009. T011 after T007; T012 after T011.
- T013 independent of T006–T007 (different file) but after T001; T014 after T013.
- T016–T018 last.
- Amendment: T019 first; T020, T021 → T022 → T023, T024 → T027; T025, T026 any time before T027; T028, T029 last.

## Parallel Opportunities

- T009, T011, T013, T015 touch different files and can run in parallel once T007 is done (T013 even earlier).

## Implementation Strategy

- MVP: Phases 1–3 (T001–T010): the storage fix, the residual check and the test. This alone repairs every caller, the greedy included.
- Then Phase 4 (confirmation run), Phase 5 (rank function), Phase 6 (polish, receipt).
