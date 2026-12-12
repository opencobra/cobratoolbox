# Tasks: Restore the code a merge dropped

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [quickstart.md](quickstart.md)
**Tests**: test-first, as Principle III requires. No new test is written. The existing tests that
the merge broke are the checks.

`V` = `specs/20261210-163718-restore-merge-drops/verification`
`R` = `specs/20261208-133922-blocker-batch-a/verification/run_tests.sh`

## Phase 1: Setup

- [X] T001 Write the merge audit to `V/merge-audit.txt`, covering:
  - the parents and base of `8ff6ab99f`;
  - the conflicted files from `git merge-tree --write-tree 8ff6ab99f^1 8ff6ab99f^2`;
  - the files where `8ff6ab99f` differs from the automatic tree;
  - for each conflicted file, the `--numstat` of base→fork, base→opencobra, and merge against
    each parent, with the verdict (dropped / kept).
- [X] T002 [P] Check that `V/failed-38.txt` lists the 38 test paths, one per line: 37 with the
  `listIndex` message, and `testPhysiologicalConstraintsHMDBbased`. Check that
  `V/touched-files-tests.txt` lists `testListBiGGModels`, `testLoadBiGGModel`,
  `testChangeGeneAssociation` and `testCheckModelPropertiesSkip`.
- [X] T003 [P] Create the baseline folder `V/baseline/` with the `upstream/develop` (`e431755b2`)
  versions of `findRxnIDs.m` and `physiologicalConstraintsHMDBbased.m`.

## Phase 2: Foundational (test-first)

- [X] T004 Run `R V/failed-38.txt V/test-first.log V/baseline`, with `MATLAB_SAFE` set. Expected:
  every test fails, the 37 with 'Output argument "listIndex" ... not assigned', and the physio
  test on its `ExclList` assertion. Summarise in `V/test-first.txt`.

## Phase 3: User Story 1 - Reaction lookups work again (P1)

**Goal**: `findRxnIDs` returns `listIndex` and expands duplicates, as #2733 specified.
**Independent test**: `testFindRxnIDs` passes, at full coverage.

- [X] T005 [US1] Write `src/analysis/exploration/findRxnIDs.m` from the blob
  `0980528a4:src/analysis/exploration/findRxnIDs.m`, byte for byte (`git show ... >`), and
  confirm that `git diff 0980528a4 -- <file>` is empty.
- [X] T006 [US1] Measure the coverage of `findRxnIDs` with `testFindRxnIDs`:
  - list line `test/verifiedTests/analysis/testExploration/testFindRxnIDs.m|src/analysis/exploration/findRxnIDs.m`
    in `V/coverage-list.txt` (use the test's real path);
  - run `specs/20261113-142115-test-backfill-tiers/tools/run_coverage.sh V/coverage-list.txt V/coverage.jsonl`;
  - expected: the test passes, with every executable line covered.

## Phase 4: User Story 2 - Excluded reactions keep their bounds (P2)

**Goal**: the `ExclList` block of #2737 is back.
**Independent test**: `testPhysiologicalConstraintsHMDBbased` passes.

- [X] T007 [US2] Insert the 7-line `ExclList` block (plan R2), with CRLF endings, into
  `src/analysis/wholeBody/PSCMToolbox/setConstraints/physiologicalConstraintsHMDBbased.m`:
  - it goes between the `end` that closes `if ~strcmp(Type,'direct')` and the function's final
    `end`;
  - write the diff `0980528a4`→fixed of this file to `V/physio-vs-opencobra.diff`, and check
    that it holds only the fork side's changes.
- [X] T008 [US2] Measure the statement coverage of the physio function with the profiler, in a
  fresh session, as batch A did:
  - run `testPhysiologicalConstraintsHMDBbased`;
  - write the result to `V/physio-coverage-profiler.txt`;
  - expected: the test passes, and the only missed statements are the 19 dead or unreachable ones
    of batch A, at their new line numbers.

## Phase 5: User Story 3 - Both sides kept, registry current (P3)

**Goal**: the fork's terminators are back, and the registry is generated and current.
**Independent test**: `known_defects.py --check` exits 0, and the four tests of the touched files
pass.

- [X] T009 [P] [US3] In `src/base/io/BiGG/listBiGGModels.m`, add `end` after the last line, with
  LF endings.
- [X] T010 [P] [US3] In `src/reconstruction/refinement/changeGeneAssociation.m`:
  - add `end` after `model.rules = columnVector(model.rules);`, before the blank lines that
    precede `function geneID = convertGeneID`;
  - add `end` after the local function's last `end`;
  - keep CRLF endings and no final newline.
- [X] T011 [P] [US3] Insert `% Known defects documented (NOT tested, NOT fixed here):` /
  `%     None found.` / `%` before `% Authors:` in:
  - `test/verifiedTests/base/testIO/testListBiGGModels.m`;
  - `test/verifiedTests/base/testIO/testLoadBiGGModel.m`;
  - `test/verifiedTests/reconstruction/testCheckModelProperties/testCheckModelPropertiesSkip.m`.
- [X] T012 [US3] Run `python3 .github/scripts/known_defects.py`, then `--check` (expected: exit
  0), to regenerate `test/known-defects.md`. Record the before and after counts in
  `V/registry.txt`.
- [X] T013 [US3] Run `checkcode` on the four source files for parse errors, then run
  `R V/touched-files-tests.txt V/touched-final.log`. Expected: passed, or skipped for a declared
  requirement such as the network. Summarise in `V/test-final.txt`.

## Phase 6: Polish and delivery

- [X] T014 Run `R V/failed-38.txt V/test-final-38.log`. Expected: 38 passed. Append the result to
  `V/test-final.txt`.
- [X] T015 [P] Check that `git diff --stat upstream/develop -- src test` lists exactly the four
  source files, the three test headers and `test/known-defects.md`.
- [X] T016 [P] Write the records:
  - `specs/20261210-163718-restore-merge-drops/review.md`;
  - `specs/20261210-163718-restore-merge-drops/pr-note.md`: the title, then a short summary first,
    then each dropped block with its impact and the code before and after, and the three unrelated
    failures;
  - the receipt `agent-runs/<UTC>-implement/implementation-receipt.md`.

  Mark this file's tasks [X].
- [X] T017 Stage only `src/`, `test/` and this feature's directory, without the logs over 1 MB
  and without `V/baseline/`. Do not stage:
  - `CLAUDE.md`;
  - `.specify/feature.json`;
  - the submodule pointers (`papers`, `tutorials`, `external/analysis/octave-networks-toolbox`);
  - `specs/20261125-161147-blocker-fixes-two/pr-note.md`.

  Scan the staged diff for machine details, paths, keys, licences and private names.
- [X] T018 Commit as the maintainer, with no co-author line. The subject is "Restore the code the
  merge of #2738 dropped", in present tense and at most 72 characters.
- [X] T019 Push the branch to `origin`. Write the prefilled compare link for
  `opencobra/cobratoolbox` `develop...farid-zare:cobratoolbox:20261210-163718-restore-merge-drops`,
  with the title and body from `pr-note.md`, and report it.

## Dependencies

- T001-T003 come before T004.
- T004 comes before T005, T007, T009-T011 (test-first).
- US1 (T005-T006), US2 (T007-T008) and US3 (T009-T013) are independent of each other.
- T014-T019 come after all three stories.

## Parallel opportunities

- T002 and T003.
- T009, T010 and T011 (different files).
- T015 and T016.
- The MATLAB runs share one machine, so they run one at a time, under the memory cap.

## Implementation strategy

US1 alone clears 37 of the 38 failures, and is the MVP. US2 and US3 complete the restore. All of
it ships in one pull request, because all of it repairs one merge.
