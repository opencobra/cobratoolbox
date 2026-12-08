# Tasks: Duplicate reaction IDs: find and act on every copy

`F` = `specs/20261130-122828-duplicate-rxn-ids`; `B` = `specs/20261113-142115-test-backfill-tiers`.

Order of the stories: US2 (`findRxnIDs`) comes first, because US1's `changeRxnBounds` uses it.
Then US1, US4 and US3.

## Phase 1: Setup

- [X] T001 Feature folder, spec, plan, research, contracts, quickstart, tasks; `F/verification/` for scripts and summaries
- [X] T002 [P] Model scan: `F/verification/scanModels.m` loads every `test/models/mat/*.mat` and `test/models/xml/*.xml`, and writes `F/verification/model-scan.txt` (the model, its number of reactions, and its duplicated IDs with counts)

## Phase 2: Foundational

- [X] T003 Baseline folder: `F/verification/baseline/` with develop's (fdea52d7b) five functions, extracted with `git show` (used for the timing and the classification; never on the path otherwise)

## Phase 3: User Story 2 - findRxnIDs returns every copy (P1)

**Independent test**: testFindRxnIDs sections for a single ID, a list with a missing ID, a repeated request, a row list, the second output, and a model without duplicates (identical output and no warning).

- [X] T004 [US2] Test first: extend `test/verifiedTests/analysis/testExploration/testFindRxnIDs.m` (scenarios US2-1 to US2-4 and the edge cases), and see it fail on develop's code
- [X] T005 [US2] Implement in `src/analysis/exploration/findRxnIDs.m` (plan Design 1), with help and a dated NOTE
- [X] T006 [US2] Timing `F/verification/timeFindRxnIDs.m` on Recon3DModel_301, new against baseline: `F/verification/timing.txt` (SC-004)

## Phase 4: User Story 1 - knock-outs and constraints reach every copy (P1)

**Independent test**: changeRxnBounds and removeRxns act on both copies and warn. FBA after a knock-out carries no flux through either copy. There is no change without duplicates.

- [X] T007 [P] [US1] Test first: extend `test/verifiedTests/reconstruction/testModelManipulation/testChangeRxnBounds.m` (US1-1, US1-2, US1-4)
- [X] T008 [P] [US1] Test first: new `test/verifiedTests/reconstruction/testRefinement/testRemoveRxns.m`: the duplicate cases (US1-3, US1-4, irrevFlag, metabolites left without reactions, SC-001 FBA) plus the main existing contract (metFlag, metRemoveMethod, outputs)
- [X] T009 [US1] Implement in `src/analysis/FBA/changeRxnBounds.m` (Design 2), with help and a NOTE
- [X] T010 [US1] Implement in `src/reconstruction/refinement/removeRxns.m` (Design 3), with help and a NOTE

## Phase 5: User Story 4 - addMultipleReactions no longer creates duplicates (P1)

**Independent test**: existing, repeated, all-existing and evars IDs are skipped with a warning, and the per-reaction options stay aligned.

- [X] T011 [US4] Test first: in `test/verifiedTests/reconstruction/testModelManipulation/testBatchAddition.m`, rewrite the two duplicate assertions to call `modelBatch` and assert the skip and warning, and add sections for US4-1 to US4-5
- [X] T012 [US4] Implement in `src/reconstruction/refinement/addMultipleReactions.m` (Design 5), with help and a NOTE

## Phase 6: User Story 3 - verifyModel reports duplicates (P2)

**Independent test**: with the option on, the Errors entry appears and simpleCheck gives false. With it off, the behaviour is as today.

- [X] T013 [US3] Test first: extend `test/verifiedTests/reconstruction/testModelGeneration/testVerifyModel.m` (US3-1 to US3-4)
- [X] T014 [US3] Implement in `src/reconstruction/modelGeneration/modelVerification/verifyModel.m` (Design 4), with help and a NOTE

## Phase 7: Verification

- [X] T015 Coverage of the five tests through `B/tools/run_coverage.sh` -> `F/verification/coverage.jsonl`; every changed line is covered or justified
- [X] T016 Suite runner `F/verification/runSuite.m` and `F/verification/run_suite.sh` (Design 7); shards of all `test/verifiedTests/**/test*.m`
- [X] T017 Full run, two 5G sessions, in the background; killed tests rerun alone with 10G
- [X] T018 Classification: failed and killed tests rerun with `F/verification/baseline/` first on the path. `F/verification/suite-summary.md` gives the counts, every failure with its class, and every test with a duplicate warning
- [X] T019 If any failure is caused by the feature, stop and report it to the maintainer before commit (maintainer: "run the tests and see if any breaks")

## Phase 8: Fixes approved after the suite run (maintainer, 2026-11-30)

- [X] T024 [US1] Test first: a section in `test/verifiedTests/reconstruction/testCheckDuplicateRxn/testCheckDuplicateRxn.m` (two copies with one ID: only the duplicate goes); see it fail
- [X] T025 [US1] Fix `src/reconstruction/modelGeneration/checkDuplicateRxn.m` (plan Design 11), with a NOTE; the test header's line numbers move with the help
- [X] T026 [US2] `test/verifiedTests/reconstruction/testModelGeneration/testTest4HumanFctExt.m`: the reference counts and their reasons (FR-014)
- [X] T027 Rerun testCheckDuplicateRxn, testMergeTwoModels, testTest4HumanFctExt and the tests of the other checkDuplicateRxn callers, with coverage of checkDuplicateRxn; the suite summary is updated

## Final Phase: Records and commit

- [X] T020 `F/review.md` (impact per function, suite table, scan, timing), and `test/known-defects.md` checked for entries that the change resolves
- [X] T021 `F/pr-note.md` to the PR standard: problem, impact, code before/after per function, plain language, no change to the maths
- [X] T022 Implementation receipt `F/agent-runs/<stamp>-implement/implementation-receipt.md`; privacy scan (`B/tools/privacy_check.sh`)
- [X] T023 Commit as the maintainer, no co-author, without the submodule pointers. Push only when asked

## Dependencies

- T003 before T006 and T018. T005 before T009, because changeRxnBounds uses the new second output.
- Each implementation comes after its test (test first). T015 to T018 come after T014.
- T002, T007 and T008 can run in parallel with other work.

## Implementation strategy

MVP: US2 + US1 (the look-up and the operations that change results). US4 and US3 follow. The
suite run comes after all five, so it measures the whole change.
