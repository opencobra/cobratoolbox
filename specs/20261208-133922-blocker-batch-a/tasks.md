# Tasks: Blocker batch A — 13 functions, 20 recorded defects

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md)
**Branch**: `20261208-110251-remove-rxns-mets-fixes` (no new branch). **Base**: `64e04bfde`.

**Format**: `- [ ] Tnnn [P] [USn] description`.
- **[P]**: can run in parallel; each function and test is a separate file.
- **The test-first rule**: each fix task follows its test task. The new assertion must fail on the
  base code first, and this is recorded in `verification/test-first.txt`.

## Phase 1: Setup

- [X] T001 Create a base worktree of `64e04bfde` in a temporary folder, for the test-first runs and the
  failure classification. Copy `runFeatureTests.m` from
  `specs/20261208-110251-remove-rxns-mets-fixes/verification/` to
  `specs/20261208-133922-blocker-batch-a/verification/`.
- [X] T002 Bring `testMinCardinalityConservationRelaxationVector.m` from branch
  `20261125-161147-blocker-fixes-two` into
  `test/verifiedTests/reconstruction/testStoichiometricConsistency/`.
- [X] T003 List the callers of the 13 functions, from
  `specs/20261113-142115-test-backfill-tiers/inventory/callgraph-raw.tsv` and `grep`, together with
  their verified tests. Write them to `verification/callers-list.txt`.

## Phase 2: User Story 1 — calls that stopped with an error (P1)

- [X] T004 [P] [US1] Test and fix `minCardinalityConservationRelaxationVector` (FR-002, both defects):
  - add the assertions, then run them on the base code: they must fail;
  - fix `src/reconstruction/modelGeneration/stoichConsistency/minCardinalityConservationRelaxationVector.m`.
- [X] T005 [P] [US1] Test and fix the index error of `useDiet` for a diet with fewer rows than
  columns (FR-003), in `testUseDiet.m` and `useDiet.m`.
- [X] T006 [P] [US1] Test and fix `SteadyComSubroutines('initialize')` without `indCom` (FR-005).
- [X] T007 [P] [US1] Test and fix `relaxFBA_cappedL1` without `toBeUnblockedReactions` (FR-006).
- [X] T008 [P] [US1] Test and fix `position` for an attribute name that occurs twice (FR-007).
- [X] T009 [P] [US1] Test and fix the three-output `findRXNFiles` call when every reaction has an RXN
  file (FR-008).
- [X] T010 [P] [US1] Test and fix `readGeneRules` for rules in parentheses, gene names that contain
  "or" or "and", and a model without rules (FR-011).
- [X] T011 [P] [US1] Test and fix `convertToIrreversible` with `orderReactions` and `C` (FR-012).
- [X] T012 [P] [US1] Test and fix `mapFormula` when no listed reaction is in the map (FR-013).

## Phase 3: User Story 2 — wrong results (P1)

- [X] T013 [US2] Test and fix `calcdGHT`'s `dHf0` (FR-004):
  - choose the reference as in research R1;
  - cover 1, 2 and 3 species, and NaN for 4 or more species.
- [X] T014 [P] [US2] Test and fix `physiologicalConstraintsHMDBbased`'s `ExclList` in the blood and
  CSF branches (FR-009).
- [X] T015 [P] [US2] Test and fix `parsave` for a structure without `rxns` (FR-010).
- [X] T016 [US2] Test and fix `readGeneRules`' `reactionKO2term` after the reordering (FR-011). This
  follows T010, in the same file.
- [X] T017 [US2] Test and fix the `C` signs of the flipped reactions in `convertToIrreversible`
  (FR-012). This follows T011, in the same file. Add the flux-mapping check of plan item 12.

## Phase 4: User Story 3 — options, output, help (P2)

- [X] T018 [P] [US3] Test and fix that `relaxFBA_cappedL1` keeps a given `minLB` (FR-006). This
  follows T007.
- [X] T019 [P] [US3] Test and fix numeric bounds in `useDiet` (FR-003). This follows T005.
- [X] T020 [P] [US3] Test that `position` prints nothing (FR-007). This follows T008.
- [X] T021 [P] [US3] Correct the help of `issueConfirmationWarning`, and test both kinds of HOME
  (FR-001).

## Phase 5: Help, coverage, registry (FR-014, FR-015)

- [X] T022 For each of the 13 functions:
  - the help states the exact behaviour;
  - a dated NOTE (2026-12-08) lists the behaviour before the fix;
  - the test header moves the defect from "Known defects documented" to the tested behaviour;
  - the header has Tier, "Coverage exemptions" and author lines.
- [X] T023 Measure the coverage of the 13 functions with `run_coverage.sh`. Write
  `verification/coverage-list.txt` and `verification/coverage.jsonl`. Add assertions until each
  function is fully covered, or document each uncovered line as an exemption.
- [X] T024 Regenerate `test/known-defects.md` and record the count (expected 913 -> 893).

## Phase 6: User Story 4 — callers (P1, FR-016)

- [X] T025 Run the callers' tests (T003) on the fixed code. Rerun each failure on the base worktree.
  Write `verification/callers.txt` and `verification/classification.txt`.
- [X] T026 Report the outcome to the maintainer before the commit: which callers' results changed,
  and why.

## Phase 7: Records and commit

- [X] T027 Write `review.md`, `pr-note.md` (each defect, its impact, the code before and after, and
  any maths in plain language) and `agent-runs/<stamp>-implement/implementation-receipt.md`.
- [X] T028 After the maintainer's go-ahead:
  - mark the tasks done;
  - run the privacy scan of the staged diff;
  - stage the source, tests, registry and this feature directory, but not `.specify/feature.json`,
    the submodules or `specs/20261125-161147-blocker-fixes-two/`;
  - commit as the maintainer, with no co-author;
  - do not push.

## Dependencies

- Phase 1 comes first.
- The function tasks of Phases 2-4 are independent across functions. On the same file they run in
  order: T005 then T019; T007 then T018; T008 then T020; T010 then T016; T011 then T017.
- Phase 5 follows Phases 2-4, Phase 6 follows Phase 5, and Phase 7 follows Phase 6.

## Implementation strategy

Work function by function. For each one: write the failing assertion, fix, run the test, then bring
it to full coverage. Phase 6 runs once, over all the callers.
