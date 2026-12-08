# Tasks: addMultipleReactions rules input; addReaction subsystems and coefficients

`F` = `specs/20261206-225119-add-rxns-rules-input`; `B` = `specs/20261113-142115-test-backfill-tiers`
(its `tools/run_coverage.sh` is the coverage runner).

**Decisions in force** (maintainer, 2026-12-06):
- stack on the duplicate-IDs branch;
- do not create missing `grRules` or `rxnGeneMat`;
- include the line-171 message fix.

**Rules for every task**:
- Run MATLAB through the memory-capped wrapper.
- Keep LF line endings.
- Keep warnings visible.
- Do not commit `.specify/feature.json` or the submodule pointers.

## Phase 1: Setup

- [X] T001 `F/verification/extract_baseline.sh <folder>`: writes the base branch's (2b5ee4f69) `addMultipleReactions.m` into a folder outside the repository, to put first on the path for the test-first runs
- [X] T002 [P] `F/verification/runFeatureTests.m`: copy of the BiGG feature's runner (runScriptFile per test, one RESULT line with status, message and the first stack frames; optional baseline folder first on the path)

## Phase 2: Foundational

- [X] T003 `F/verification/knockoutExample.m` (research R2): build the model `EX_a: -> a`, `R1: a -> b` (gene g1), `EX_b: b ->` with `createModel` and `buildRxnGeneMat`; add N1 (`a -> b`) with `'rules', {'x(1)'}`; set the objective to EX_b; print N1's rule, grRule and rxnGeneMat row, the reactions that `deleteModelGenes(m2, 'g1')` constrains, and the FBA maximum before and after. Run it with the baseline first and then on the new code, into `F/verification/knockout.txt`.

## Phase 3: User Story 1 - Reactions added with a rules input carry consistent gene information (P1)

**Independent test**: new sections of `testBatchAddition` covering the three triggers, the genes list, existing entries unchanged, and the knock-out reaching N1.

- [X] T004 [US1] Test first: add a section `%% A rules input updates grRules and rxnGeneMat (feature 20261206-225119-add-rxns-rules-input)` to `test/verifiedTests/reconstruction/testModelManipulation/testBatchAddition.m`, using the small model of research R1 (`createModel` plus `buildRxnGeneMat`, no solver):
  - **`'rules', {'x(1)', ''}`**: N1's grRule is `'g1'`, N2's is `''`, rxnGeneMat rows 3 and 4 are `[1]` and `[0]`, and the entries of R1 and R2 are unchanged.
  - **`'rules', {'x(1) | x(2)', ''}, 'genes', {'g9';'g1'}`**: genes `{'g1';'g9'}`, N1's rule `'x(2) | x(1)'`, grRule `'g9 or g1'`, rxnGeneMat row `[1 1]`, and two columns.
  - **The same calls on `rmfield(m, 'rules')`**: no error, and the three fields agree.
  - **A model without `grRules` and `rxnGeneMat`**: these fields are still absent after the call (R4).
  - **The knock-out**: `[~, ~, constrRxns] = deleteModelGenes(m2, 'g1')` on the knock-out model of T003 contains both R1 and N1, and the knocked-out model has `lb = ub = 0` for N1.

  Run it with the baseline first: it must fail. Record the result in `F/verification/test-first.txt`.
- [X] T005 [US1] Implement in `src/reconstruction/refinement/addMultipleReactions.m` (plan, Design): `model.rules` -> `newmodel.rules` in `rulesToUpdate`, `cGrRules` from `newmodel.rules`, and `model.genes` -> `newmodel.genes`. T004 passes.

## Phase 4: User Story 2 - A wrongly sized option gives its own message (P2)

**Independent test**: `testBatchAddition` asserts the intended message for a matrix-shaped `lb`.

- [X] T006 [US2] Test first: in `testBatchAddition.m`, assert that `addMultipleReactions(modelBatch, {'ExA', 'CS', 'BToC'}, {'A', 'b', 'c'}, eye(3), 'lb', ones(2, 3))` stops with the message `The supplied field lb has dimension 3x2. But should be a 3x1 vector` (try/catch and `ME.message`). Remove the cosmetic entry from the header's "Known defects documented", and add a line under Authors. It must fail with the baseline (record).
- [X] T007 [US2] Implement line 171 of `src/reconstruction/refinement/addMultipleReactions.m`: pass `size(values,1), size(values,2)`. T006 passes.

## Phase 5: Polish & Cross-Cutting Concerns

- [X] T008 Help of `addMultipleReactions.m`: a dated NOTE (2026-12-06) on the rules input (grRules and rxnGeneMat of the new reactions follow the rules; a model without a rules field works) and on the message fix.
- [X] T009 Regenerate `test/known-defects.md` with `python3 .github/scripts/known_defects.py`. The count drops by one (the line-171 entry).
- [X] T010 Coverage: `B/tools/run_coverage.sh` for `testBatchAddition` and `addMultipleReactions.m`, into `F/verification/coverage.jsonl`. Every changed line is covered. List the remaining uncovered lines and their reasons in `F/review.md`.
- [X] T011 [P] Callers' tests on the new code: testGenerateRules, testMergeTwoModels, testUpdateGenes, testFastFVA, testSetFeedingFastingConstraints and testBiomassPrecursorCheck, plus testBatchAddition, into `F/verification/callers.txt`. If any test fails, stop and report before committing.
- [X] T012 Records:
  - `F/review.md`: impact, verification, decisions, and the interplay with blocker-fixes-two (research R6);
  - `F/pr-note.md`, to the PR standard. It begins with the stacking note: merge after the duplicate-reaction-IDs PR, and only if that PR is approved. Then: the problem, the impact (the knock-out example), the code before and after, and the tests;
  - the receipt `F/agent-runs/<timestamp>-implement/implementation-receipt.md`.
- [X] T013 Privacy scan of the staged diff. Stage `src`, the test, `test/known-defects.md` and `F/`. Commit as the maintainer without a co-author. Do not push.

## Phase 6: addReaction (added 2026-12-06, US3-US5)

**Independent test**: a new `testAddReaction`, with the triggers of research R7 and the unchanged cases.

- [X] T014 Extend `F/verification/extract_baseline.sh` to also write `addReaction.m` (2b5ee4f69) into the folder.
- [X] T015 [US3] [US4] [US5] Test first: new `test/verifiedTests/reconstruction/testRefinement/testAddReaction.m`. Use the header format of the toolbox tests: Purpose, "Function under test: src/reconstruction/refinement/addReaction.m", "Known defects documented (NOT tested, NOT fixed here): None found.", Authors. It uses `prepareTest()` and no solver, on the model of research R7.
  - **US3**:
    - N1 from `{'a[c]','b[c]'}` without coefficients has the column -1 and -1;
    - an explicit empty `stoichCoeffList` gives the same;
    - existing R1 changed with `{'a[c]','c[c]'}`, `{'b[c]','a[c]'}` or `{'c[c]'}` and no coefficients stops with `COBRA:addReaction:missingStoichCoeffs`; with coefficients `[-1 1]` the change is made;
    - with coefficients `[-1 2]`, and with a formula, the results are as given.
  - **US4**:
    - R1's bound change keeps `{'Glyc'}`, and the bound is changed;
    - R2's formula change keeps its subsystem;
    - a model with text subsystems keeps the text entry, `isequal` with the original;
    - an explicit `'subSystem', 'New'` gives `{'New'}`;
    - a new reaction without `subSystem` gets `{''}`.
  - **US5**: `[r, ex] = addReaction(..., 'checkDuplicate', true)` gives `ex == 1`, `m.rxns{ex}` is `'R1'`, and the model is unchanged.

  Run it with the baseline first (T014): it must fail. Record the result in `F/verification/test-first-addReaction.txt`.
- [X] T016 [US3] Implement plan "Design: addReaction" 1 in `src/reconstruction/refinement/addReaction.m` (keep CRLF).
- [X] T017 [US4] Implement plan "Design: addReaction" 2 (the subsystem write guard).
- [X] T018 [US5] Correct the OUTPUTS help of `rxnIDexists`. Update the help of `stoichCoeffList` (-1 for a new reaction; required when an existing reaction's metaboliteList is changed). Add a dated NOTE (2026-12-06) for T016-T018. T015 passes.
- [X] T019 Regenerate `test/known-defects.md` (no addReaction entry exists on this branch: check that the count is unchanged).
- [X] T020 Coverage: `B/tools/run_coverage.sh` for `testAddReaction` and `addReaction.m`, into `F/verification/coverage-addReaction.jsonl`. Every changed line is covered. List the uncovered lines in `F/review.md`.
- [X] T021 [P] Callers' tests of addReaction on the new code: every `test/verifiedTests/**/test*.m` that calls `addReaction(` (list them with `git grep`), plus testAddReaction, into `F/verification/callers-addReaction.txt`. If any test fails, stop and report before committing.
- [X] T022 Records: extend `F/review.md`, `F/pr-note.md` (title, summary, an addReaction section with the code before and after, and tests) and a new receipt `F/agent-runs/<timestamp>-implement/implementation-receipt.md`.
- [X] T023 Privacy scan, stage, and commit as the maintainer without a co-author. Do not push.

## Phase 7: Full coverage of the two tests (added 2026-12-06, FR-013)

**Independent test**: the coverage runs of `testAddReaction` (addReaction.m) and `testBatchAddition` (addMultipleReactions.m) show 100%, or every missed line is listed with its reason in the header's "Coverage exemptions".

- [X] T024 `testAddReaction.m`: move `prepareTest()` after `cd(fileDir)`, and add "Tier 2 (model manipulation, no solver)" and a "Coverage exemptions" section to the header. Add sections for the lines missed in `F/verification/coverage-addReaction.jsonl`:
  - the deprecated positional signature: a formula, a list with coefficients, a `{id, name}` rxnID, the missing-coefficient error, an empty second argument, and the invalid-parameter error;
  - an ID that is already a variable (`addCOBRAVariables`);
  - a model with only the legacy `subSystem` field;
  - "No stoichiometry found";
  - creating `rxnNames` and `subSystems` on a model without them;
  - repeated metabolites merged, with the warning;
  - `printLevel` 1 and 2 output (`evalc` of the call, the call's own output only);
  - `geneNameList`/`systNameList`;
  - several identical reactions (the first is returned);
  - the `try`/`catch` around the column append (lines 430-434): find an input that reaches it. If it can only be reached by a defect (the catch swallows the error and prints 'test'), record the defect in the header (III-Defects, with TRIGGER, OBSERVED, EXPECTED and LINES) and report it to the maintainer, without fixing it unless they approve.
- [X] T024b (FR-014, maintainer 2026-12-06: "Fix both on this branch") In `src/reconstruction/refinement/addReaction.m` (keep CRLF): rethrow the parse error of the deprecated signature when it is not the invalid-parameter-name case, and remove the `try ... catch disp('test')` around the column append. Add both to the dated NOTE. Test both in T024: an invalid coefficient in the deprecated signature stops; an inconsistent model stops, and no corrupted model is returned.
- [X] T025 `testBatchAddition.m`: check that its header declares a Tier and calls `prepareTest` after `cd(fileDir)` (add them if missing). Cover lines 109 (`rxnIDs` not a cell array), 113 (repeated metabolites) and 174-175 (an excluded field, with its warning).
- [X] T026 Rerun coverage for both (`F/verification/coverage.jsonl`, `F/verification/coverage-addReaction.jsonl`), and run both tests and `known_defects.py`. Update `F/review.md`, `F/pr-note.md` (the coverage numbers and any new defect) and a receipt.
- [X] T027 Privacy scan, stage, and commit as the maintainer without a co-author. Do not push.

## Dependencies

- T001 and T002 come first. T003 needs T001 and T002.
- US1: T004, then T005. US2: T006, then T007. Both edit the same two files, so they run in sequence: T004, T005, T006, T007.
- T008 and T009 follow T007. T010 and T011 follow T009. T012 follows T010 and T011, and T013 comes last.
- Phase 6 follows T013: T014, then T015, then T016-T018 (same file, in sequence), then T019, then T020 and T021, then T022 and T023.
- Phase 7 follows T023: T024 and T025 (different files, so in parallel), then T026, then T027.

## Parallel opportunities

- T002 can run with T001.
- T011 can run with T010.

## Implementation strategy

- **MVP**: US1, the gene-rule consistency, which affects results.
- **Then**: US2 (a message only), then the records.
