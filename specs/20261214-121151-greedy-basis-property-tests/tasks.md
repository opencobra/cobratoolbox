---
description: "Task list for feature 20261214-121151-greedy-basis-property-tests"
---

# Tasks: Property checks, not reference bases, in the greedyExtremeRayBasis tests

**Input**: Design documents from `specs/20261214-121151-greedy-basis-property-tests/`

**Prerequisites**: plan.md, spec.md, research.md (R1-R10), data-model.md, contracts/assertValidBasis.md, quickstart.md

**Tests**: the feature IS a test change. Each story is verified by running the two tests by name
(narrowest first: `testGreedyExtremeRayBasisResume`), plus `testCheckNullspaceBasis` as a guard on
the oracle. Verification output goes to `specs/20261214-121151-greedy-basis-property-tests/verification/`.

**Organization**: tasks are grouped by user story (spec.md: US1 P1, US2 P1, US3 P2).

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an incomplete task)
- **[Story]**: US1, US2, US3 (spec.md)

## Path Conventions

- `TT` = `test/verifiedTests/analysis/testTopology`
- `FD` = `specs/20261214-121151-greedy-basis-property-tests`
- Line numbers are those of `develop` at 25990cea6 (research R6); re-locate by the quoted text, since
  earlier edits shift them.

---

## Phase 1: Setup

**Purpose**: baselines and facts the edits depend on. No test file changes.

- [X] T001 Record the baseline: run `testGreedyExtremeRayBasisResume.m`, `testGreedyExtremeRayBasis.m` and `testCheckNullspaceBasis.m` by name from `TT` in one MATLAB session on the unmodified branch, without `evalc`; write pass/fail and wall time of each to `FD/verification/baseline.txt`, and copy the times into research.md R7 (SC-005 reference). Both must pass before any edit: a research run on 2026-12-14 (R2026a, `evalc`, after other MATLAB work in the session) had `testGreedyExtremeRayBasis` fail after 600 s with "the time budget must bound a run that rejects every candidate" (it passed on CI the same day). If it fails again in a fresh session, stop and report it as a pre-existing defect (III-Defects) instead of proceeding
- [X] T002 [P] Record `mcp__matlab__check_matlab_code` messages of `TT/testGreedyExtremeRayBasis.m` and `TT/testGreedyExtremeRayBasisResume.m` before the change in `FD/verification/checkcode-before.txt`
- [X] T003 [P] Read `TT/greedyBiasOffBaseline.mat` once and write each entry's `name`, `seed`, `leftRight`, `solverUsed` into research.md R3 (the rewritten section hard-codes these calls, plan D4)
- [X] T004 [P] Verify by enumeration the extreme rays of the left cones of `N2` (fixture F2, `TT/testGreedyExtremeRayBasis.m` ~l. 789) and `S4 = [1;-1;0]` (F4, ~l. 827): for every support subset, test non-negativity and `nnz(s) - rank(N(s,:)) == 1`; write the rays found to `FD/verification/coneRays.txt` and correct research.md R6's class-(d) comments if they differ (FR-014)

---

## Phase 2: Foundational

**Purpose**: the property assertion every story uses (plan D1, contract).

**⚠️ CRITICAL**: no section can be rewritten before this phase is complete.

- [X] T005 [P] Add local function `assertValidBasis(model, Zpos, status, param, label, checkExtreme, mustPass)` at the end of `TT/testGreedyExtremeRayBasis.m`, exactly as `FD/contracts/assertValidBasis.md` specifies (calls `checkNullspaceBasis`; extremality by `nnz(s) - rank(full(Sop(s,:))) == 1`; no `evalc`, no `try/catch`, prints nothing; optional-argument defaults by `exist`, VII-D)
- [X] T006 [P] Add the same local function, identical text, at the end of `TT/testGreedyExtremeRayBasisResume.m`
- [X] T007 Smoke-test the assertion outside the tests: `assertValidBasis` is a local function, so extract its text from `TT/testGreedyExtremeRayBasis.m` into `FD/verification/assertValidBasis.m` (a script in `FD/verification/extractAssertValidBasis.m` does the extraction and asserts the copy is byte-identical to the function text in BOTH test files); with that copy on the path, confirm `verdict.failed == ''` on the seven configurations of research R3, `''` on an empty `0 x m` basis of a full-row-rank matrix (nullity 0), and `'incomplete'` for a status with `outcome = 'incomplete'` (spec edge cases); record in `FD/verification/assertValidBasis-smoke.txt`

**Checkpoint**: the assertion exists and accepts every basis the current function returns.

---

## Phase 3: User Story 1 - A valid basis passes on any machine (Priority: P1) 🎯 MVP

**Goal**: no section compares with a stored basis or path count; each asserts the properties.

**Independent Test**: both tests pass by name; a permuted, positively rescaled copy of each returned basis also passes `assertValidBasis` (SC-004).

- [X] T008 [US1] In `TT/testGreedyExtremeRayBasis.m`, rewrite section "Orthogonal bias and sparse basis off: bit-for-bit the function before feature 20261114-195926 (SC-004)" (~l. 1041-1070) per plan D4: no `load` of `greedyBiasOffBaseline.mat`; for the left (ecoli `S`) and right (ecoli `S'`) calls with the seeds and `leftRight` from T003, the same `offParam` minus `'solver', 'gurobi'`, call `assertValidBasis(..., checkExtreme = true, mustPass = true)`; keep the assertion that the bias is reported off with no biased objective; drop the solver-mismatch skip (FR-009)
- [X] T009 [US1] In `TT/testGreedyExtremeRayBasis.m`, rewrite section "Reproduction of earlier releases, up to rounding (FR-004, SC-004)" (~l. 1281-1345) per plan D4, renamed "Search settings of earlier releases: valid and reproducible": no `load` of `greedyReproductionReference.mat`; for configs P and D on `sparseModel` with `rng(1)`, `assertValidBasis(..., true, true)`; keep the `lusolSeed off / search` status assertion; remove the gurobi-only `if` (FR-009) and `'solver', 'gurobi'`; remove the calls to `assertSameBasisControls` and `assertTraceControls`; keep `optionsP`/`ZposP` for T014
- [X] T010 [US1] In `TT/testGreedyExtremeRayBasisResume.m`, rewrite section 1b (~l. 47-108) per plan D4 and research R10: keep the iDopaNeuroC construction, the skip without `papers`, the options and `rng(20261025)`; replace the baseline `load`, `sameBasisUpToRounding` and count comparisons by `assertValidBasis(dopa, ZposD, sD, <options>, 'iDopaNeuroC', true, true)`; drop `ZD` from the outputs if unused; `fprintf` one line: rays found and "valid"
- [X] T011 [US1] Run `TT/testGreedyExtremeRayBasisResume.m` by name; must pass; save output to `FD/verification/test-us1-resume.txt`
- [X] T012 [US1] Run `TT/testGreedyExtremeRayBasis.m` by name; must pass; save output to `FD/verification/test-us1-main.txt`
- [X] T013 [US1] SC-004: re-run `FD/verification/extractAssertValidBasis.m` (the copy must still be byte-identical), then with a script `FD/verification/permutedRescaled.m` using that copy, for each of the replaced configurations, permute the returned rays and multiply each by a random positive factor in [0.5, 10], and confirm `assertValidBasis` passes; save output to `FD/verification/sc004.txt`

**Checkpoint**: US1 complete; the tests no longer depend on which valid basis is returned.

---

## Phase 4: User Story 2 - An invalid basis is still caught (Priority: P1)

**Goal**: one negative control per property (plan D3, research R5).

**Independent Test**: each control is rejected and `verdict.failed` names its property.

- [X] T014 [US2] In `TT/testGreedyExtremeRayBasis.m`, after the rewritten reproduction section, add the five negative controls of research R5 built from `ZposP` with `mustPass = false`: negative entry (`failed == 'negative'`), residual too large on the first zero entry of row 1 whose row of the operative matrix is non-zero (`'inaccurate'`), duplicate ray (`'rankDeficient'`), missing ray (`'rankDeficient'` or `'count'`), non-extreme row 1 := row 1 + row 2 (`'nonExtreme'`, with `checkExtreme = true`); each asserted with a message naming the control
- [X] T015 [US2] Run `TT/testGreedyExtremeRayBasis.m` by name; must pass; save to `FD/verification/test-us2.txt`; also confirm once, interactively, that each control's `verdict.message` names the property (paste the five messages into that file)

**Checkpoint**: US1 and US2 complete.

---

## Phase 5: User Story 3 - Determinism and copied rays still checked exactly (Priority: P2)

**Goal**: same-session determinism in each replaced section (plan D2); copied-ray checks untouched; FR-014 comments.

**Independent Test**: second seeded call equals the first bit for bit; `git diff` shows no change to class (a)-(c) comparisons.

- [X] T016 [P] [US3] In `TT/testGreedyExtremeRayBasis.m`, in the bias-off section (both calls) and the reproduction section (P and D), re-seed, call again with the same arguments, and assert `isequal` of `Zpos`, `raysFound` and `nLPSolves` (plan D2)
- [X] T017 [P] [US3] In `TT/testGreedyExtremeRayBasisResume.m` section 1b, keep the `nRestarts == 0` assertion as the stated precondition of determinism, re-seed `rng(20261025)`, call again, assert `isequal` of `ZposD` and of `raysFound` and `nLPSolves`
- [X] T018 [US3] In `TT/testGreedyExtremeRayBasis.m`, add the FR-014 comments at F2 (~l. 799 and the right-mode ~l. 879) and F4 (~l. 836, 847) with the extreme rays verified in T004; change no assertion
- [X] T019 [US3] Review `git diff` of both test files against research R6: every comparison of class (a), (b), (c) is byte-identical except comment lines; write the check to `FD/verification/fr014-review.txt`
- [X] T020 [US3] Run both tests by name; must pass; save to `FD/verification/test-us3.txt`

**Checkpoint**: all stories complete.

---

## Phase 6: Polish & Cross-Cutting

- [X] T021 [P] Remove now-unused local functions from `TT/testGreedyExtremeRayBasis.m`: `sameBasisUpToRounding`, `assertSameBasisControls`, `basisDifference`, `runEnvironment`, `reproductionTrace`, `nonDefaultLPParameters`, `parameterValue`, `assertTraceControls` (confirm each has no caller with `grep` first)
- [X] T022 [P] Remove now-unused local functions from `TT/testGreedyExtremeRayBasisResume.m`: `sameBasisUpToRounding`, `assertSameBasisControls`, `basisDifference`, `runEnvironment` (confirm no caller first)
- [X] T023 Delete `TT/greedyBiasOffBaseline.mat`, `TT/greedyReproductionReference.mat`, `TT/greedyIDopaNeuroCLeftBaseline.mat` with `git rm`; confirm `git grep` of the three names under `test/` returns nothing (SC-002)
- [X] T024 [P] Rewrite the header comments (FR-012) of `TT/testGreedyExtremeRayBasisResume.m` (Purpose bullets on the baseline and "compared up to rounding") and the comments of the three rewritten sections: what is checked, that a non-negative nullspace basis is not unique (positive rescaling, integer bases included, and other extreme rays), and that copied rays stay exact; leave "Known defects documented" unchanged
- [X] T025 `mcp__matlab__check_matlab_code` on both files; no message beyond those in `FD/verification/checkcode-before.txt`; save to `FD/verification/checkcode-after.txt`
- [X] T026 Run `testGreedyExtremeRayBasisResume.m`, `testGreedyExtremeRayBasis.m`, `testCheckNullspaceBasis.m` by name in one fresh session (`clear functions; rehash` first) with wall times; each passes and each test's time is within +10% or +5 s, whichever is larger, of T001 (SC-001 local, SC-005 as amended at Gate 3); save to `FD/verification/test-final.txt`
- [X] T027 [P] `python3 .github/scripts/known_defects.py --check` on the branch and on `develop`; same output (FR-013); save to `FD/verification/known-defects.txt`
- [X] T028 [P] `git diff --stat develop` lists only the two tests, the three deleted `.mat` files and `FD/` (plus `CLAUDE.md` plan pointer and `.specify/feature.json`) (SC-006); save to `FD/verification/diff-scope.txt`
- [X] T029 Write the implementation receipt at `FD/agent-runs/<UTC-timestamp>-greedy-basis-property-tests/implementation-receipt.md` (constitution ledger: Prompt, Final response, Diff summary, Tests, Unresolved issues); note SC-001 on CI as pending until the PR's CI run

---

## Dependencies & Execution Order

- Phase 1 (T001-T004) → Phase 2 (T005-T007) → US1 (T008-T013) → US2 (T014-T015) → US3 (T016-T020) → Polish (T021-T029).
- US2 needs `ZposP` from T009; US3 edits the sections US1 rewrote, so it follows US1.
- T021/T022 only after T008-T010 and T014 (the old helpers are called until then).
- T023 only after T008-T010 (the files are loaded until then).
- T026 after every edit; T029 last.

## Parallel Opportunities

- T002, T003, T004 together (read-only).
- T005 and T006 (different files).
- T016 and T017 (different files).
- T021, T022, T024 (T024 touches both files' comments; run after T021/T022 if done by one agent), T027, T028.

## Implementation Strategy

- **MVP**: Phases 1-3 (US1). After T012 both tests pass without any stored basis.
- Then US2 (the replacement keeps its power to catch a wrong basis), US3 (determinism, FR-014), Polish.
- The SC-001 CI half is verified after the PR is opened, outside this task list's implementation run.
