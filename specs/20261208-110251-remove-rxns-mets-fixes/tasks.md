# Tasks: removeRxns constraint options; removeMetabolites removals

`F` = `specs/20261208-110251-remove-rxns-mets-fixes`; `B` = `specs/20261113-142115-test-backfill-tiers`
(its `tools/run_coverage.sh` is the coverage runner); `DUP` = `specs/20261130-122828-duplicate-rxn-ids`
(its `verification/runSuite.m` and `run_suite.sh` are the suite-runner design reused here). The base
commit is `ffdc57f96` (tip of `20261206-225119-add-rxns-rules-input`).

**Decisions in force** (maintainer, 2026-12-08):
- fix the code to the help's meaning of `'exclusive'` and `'inclusive'`;
- switch the explicit `'inclusive'` callers to `'exclusive'`;
- check whether any caller's result changes, and report before the commit.

**Rules for every task**:
- Run MATLAB through `~/.local/bin/matlab-safe`.
- Keep each file's line endings (check with `file`).
- Keep warnings visible: no `evalc`.
- Do not stage `.specify/feature.json` or the submodule pointers.

## Phase 1: Setup

- [X] T001 `F/verification/extract_baseline.sh <folder> [commit]`: writes the base commit's
  `removeRxns.m`, `removeMetabolites.m` and the 7 edited `src` callers into a folder outside the
  repository (put first on the path for test-first and classification runs).
- [X] T002 [P] `F/verification/runFeatureTests.m`: copy of
  `specs/20261206-225119-add-rxns-rules-input/verification/runFeatureTests.m` (runScriptFile per
  test, one RESULT line per test; optional baseline folder first on the path).

## Phase 2: Foundational

- [X] T003 Check the line endings of every file to edit (`file`), and record them in `F/review.md`
  notes (used when editing).

## Phase 3: User Story 1 - The constraint options do what their names say (P1)

**Independent test**: `testRemoveRxns` checks, on the four-constraint example, the rows each
option removes, the kept rows' coefficients and `ctrsRemovedList`.

- [X] T004 [US1] Test first: in `test/verifiedTests/reconstruction/testRefinement/testRemoveRxns.m`,
  add a section `%% ctrsRemoveMethod (feature 20261208-110251-remove-rxns-mets-fixes)` on the
  example of the spec's Background (constraints `mixed12`, `mixed34`, `only1`, `empty`; remove R1).
  Assert:
  - **default**: kept `{'mixed12';'mixed34'}`, `C` = `[1 0 0; 0 1 1]` (mixed12 lost its R1
    entry), `d` and `dsense` kept for these rows, `ctrsRemovedList = {'only1';'empty'}`;
  - **`'exclusive'` given explicitly**: the same;
  - **`'inclusive'`**: kept `{'mixed34'}`, removed `{'mixed12';'only1';'empty'}`;
  - **`'legacy'`**: the default's model and list;
  - **with `ctrNames`**: they follow the rows;
  - **an unknown method**: error `COBRA:removeRxns:ctrsRemoveMethod`;
  - **no constraint removed** (remove R4 from a model whose only constraint is `mixed12`):
    `ctrsRemovedList` is `cell(0,1)`, no message printed.

  Run it with the baseline folder first: it must fail. Record it in
  `F/verification/test-first.txt`.
- [X] T005 [US1] Implement the constraint block of `src/reconstruction/refinement/removeRxns.m`
  (plan, Design 1-4): the row masks, the options, the `otherwise` error, one removal through
  `removeFieldEntriesForType(modelOut, ~selectConstraints, 'ctrs', numel(selectConstraints))`, the
  message, and `ctrsRemovedList`. T004 passes.
- [X] T006 [P] [US1] Switch `'ctrsRemoveMethod','inclusive'` to `'exclusive'` (that word only) at the
  7 `src` sites and the 2 `test/tutorialDerived` sites listed in `F/plan.md`; confirm with `grep`
  that no `'inclusive'` ctrs call remains outside the submodules.

## Phase 4: User Story 2 - 'infeasible' keeps the reduced model feasible (P1)

**Independent test**: `testRemoveRxns` checks the infeasible example and a still-feasible shared
row, and runs FBA on the result.

- [X] T007 [US2] Test first: in `testRemoveRxns.m`, section `%% ctrsRemoveMethod 'infeasible'`:
  - **The Background example** (`mixed12: v1 + v2 >= 15`, `only1: v1 >= 7`, `mixed34: v3 + v4 <= 1`,
    `ub = 10`): kept `{'mixed34'}`, removed `{'mixed12';'only1'}`, and `optimizeCbModel` on the
    result has `stat == 1`.
  - **`mixed12` with `d = 5`** (`v2 >= 5` can be met): it is kept as `v2 >= 5`.
  - **A model with extra variables**: one row with an extra-variable entry is tested with its `D`
    entry and the `evarlb`/`evarub` bounds.

  Use `prepareTest('needsLP', true)`. It must fail with the baseline (record).
- [X] T008 [US2] Implement the `'infeasible'` case (plan, Design 2). T007 passes.

## Phase 5: User Story 3 - The removed lists are lists, and the model stays consistent (P2)

**Independent test**: `testRemoveRxns` checks the list forms, `C` without `ctrs`, and `D`.

- [X] T009 [US3] Test first: in `testRemoveRxns.m`, section `%% Removed lists and extra variables`:
  - `metFlag` false gives `metRemovedList` = `cell(0,1)`;
  - a model without `C` gives `ctrsRemovedList` = `cell(0,1)`;
  - `rmfield(m,'ctrs')` with every option gives the logical vector of removed rows
    (`[false;false;true;true]` for the default; `legacy` does not stop);
  - the model with an extra variable (`evars`, `D`, `E`, `evarlb`, `evarub`, `evarc`): after the
    default removal, `size(D,1) == numel(ctrs)` and
    `verifyModel(o,'simpleCheck',true)` has no `inconsistentFields`.

  It must fail with the baseline (record).
- [X] T010 [US3] Implement `metRemovedList = cell(0,1)` for `metFlag` false, and the list forms of
  Design 4. T009 passes.

## Phase 6: User Story 4 - removeMetabolites removes what it is asked to (P2)

**Independent test**: new `testRemoveMetabolites` covers every branch of the function.

- [X] T011 [US4] Test first: new
  `test/verifiedTests/reconstruction/testRefinement/testRemoveMetabolites.m`. Give it the full
  header (Purpose, Function under test, Tier, Coverage exemptions, Known defects documented),
  `prepareTest()` after `cd(fileDir)`, and no solver. Sections:
  - **Remove one metabolite** with the default (`'inclusive'`): the metabolite and every reaction
    involving it are removed, and `rxnRemovedList` lists them.
  - **`'exclusive'`**: only reactions left with no metabolite are removed.
  - **`'legacy'`**: the same, through the reduced matrix.
  - **An unknown method**: error 'rxnRemoveMethod not recognised'.
  - **`removeRxnFlag` false**: the reactions stay, and `rxnRemovedList` is `cell(0,1)`.
  - **Every metabolite removed**: 0 x 0 `S`, and `rxnRemovedList` holds the four reactions, also
    with two outputs.
  - **A model with no reactions** (2 x 0): one metabolite removed, `rxnRemovedList` empty.
  - **A "dummy" metabolite with a method given**: the reactions stay, with the warning.
  - **Genes and metabolite fields follow** (e.g. `metNames`).
  - **On a model with `C`**: the constraint rows follow `removeRxns`' default (a shared row is kept
    without the removed column).

  It must fail with the baseline (record).
- [X] T012 [US4] Implement in `src/reconstruction/refinement/removeMetabolites.m`: delete the early
  return, and `rxnRemovedList = cell(0,1)` when `removeRxnFlag` is false. T011 passes.

## Phase 7: Help, full coverage and registry (FR-013, FR-014)

- [X] T013 Help of `removeRxns.m`:
  - every `ctrsRemoveMethod` option, exactly as in `F/contracts/`, including the per-row test of
    `'infeasible'`, empty rows, `D`, and the "fixing the flux at 0" meaning;
  - the three outputs;
  - a dated NOTE (2026-12-08) with before and after.

  Help of `removeMetabolites.m`:
  - `removeRxnFlag` and `rxnRemoveMethod` exactly: what each method removes, the "dummy" rule,
    and that constraints follow `removeRxns`' default;
  - the outputs;
  - a dated NOTE.
- [X] T014 `testRemoveRxns.m` header:
  - Purpose updated;
  - Tier;
  - remove the five fixed defect entries and the exemption that relied on them;
  - "Known defects documented … None found." if none is left.

  Cover the remaining old paths (positional form, irrevFlag, etc. are already covered; check the
  coverage report).
- [X] T015 Coverage: `B/tools/run_coverage.sh` with `F/verification/coverage-list.txt` (both
  test|source pairs) into `F/verification/coverage.jsonl`. Cover every reachable missed line in the
  same change; document truly unreachable ones as exemptions in the test header.
- [X] T016 Regenerate `test/known-defects.md` (`python3 .github/scripts/known_defects.py`). The
  five removeRxns entries are gone (removeMetabolites' entries live only in #2730's branch).

## Phase 8: User Story 5 - Downstream comparison (P1, FR-015)

**Independent test**: `F/verification/compare-summary.md` classifies every recorded call and
explains every difference.

- [X] T017 [US5] `F/verification/compareShim/removeRxns.m` and `removeMetabolites.m` (shim
  templates, plan Design 6). Each shim:
  1. finds the caller (`dbstack`, the first frame outside the shim);
  2. maps `'exclusive'` back to `'inclusive'` for the base call at the 9 switched sites (matched
     by caller file name);
  3. calls `*_base` and `*_new`;
  4. compares the outputs (the model field by field with `isequaln`; the lists);
  5. appends one JSON record (data-model.md) to the global `REMOVE_COMPARE_LOG`, with the test
     name from the global `REMOVE_COMPARE_TEST`;
  6. returns the new outputs.

  A base error is recorded; a new error is rethrown.

  `F/verification/makeShim.sh <folder> <base commit>` writes the four renamed copies (function
  name and the call to the other function renamed to the same version) and the two shims into
  `<folder>`.
- [X] T018 [US5] Shim self-check, `F/verification/checkShim.m`. On the Background examples, it
  confirms:
  - that a call through the shim returns the new outputs;
  - that it records `same = false` with the right `differs` for the default on the constraint
    model;
  - `same = true` for a model without `C` and with metFlag true;
  - `listOnly = true` for metFlag false;
  - the `'inclusive'` mapping, through a temporary caller file named like a switched site.

  Record the output in `F/verification/shim-check.txt`.
- [X] T019 [US5] `F/verification/runCompareSuite.m` (`DUP`'s `runSuite.m` plus: the shim folder
  first on the path after every `restoreEnvironment`, and the global test name set before each
  test) and `F/verification/run_compare_suite.sh <list> <records.jsonl> <calls.jsonl> <log>
  <shim folder> [mem]` (`DUP`'s `run_suite.sh` design).

  Build the list `F/verification/suite-list.txt`: every `test/verifiedTests/**/test*.m`, plus the
  two edited `tutorialDerived` scripts. Split it in two halves, and run both halves in parallel
  (5G each), in the background.
- [X] T020 [US5] Classify every failed or killed test: rerun it alone (10G) with
  `extract_baseline.sh`'s folder first on the path, and record the result in
  `F/verification/classification.txt`.
- [X] T021 [US5] `F/verification/summarize_compare.py` writes:
  - `F/verification/calls.tsv`;
  - `F/verification/suite-results.tsv`;
  - `F/verification/compare-summary.md`: counts of calls (same / list-form only / different / base
    error), the differing calls grouped by call site, with the fix that explains each, and the
    caller tests' statuses.

  For each differing call site, read the caller's code. Say whether the caller's result changes,
  and how; for an `'infeasible'` caller, check the FBA status of its model before and after.
- [X] T022 [US5] Report the summary to the maintainer before the commit (FR-015). If a test is
  caused to fail by the change, stop there and ask.

## Phase 9: Polish & records

- [X] T023 Callers' tests rerun on the final code (`runFeatureTests.m`): `testRemoveRxns`,
  `testRemoveMetabolites`, `testConstraintModifciation`, and the tests of the 7 switched callers
  that exist, into `F/verification/callers.txt`.
- [X] T024 Records:
  - `F/review.md`: impact tables, verification, decisions, interplay (#2730 adds
    `testRemoveMetabolites.m` too: keep this branch's file; #2730's `removeRxns` entries in
    `testRemoveRxns.m` conflict likewise);
  - `F/pr-note.md`: it opens with "merge after the add-rxns-rules-input PR and #2733, if
    approved", then each defect in plain language with the maths of the constraint options, code
    before and after, impact (downstream report), the submodule calls, and tests;
  - the receipt `F/agent-runs/<stamp>-implement/implementation-receipt.md`.
- [ ] T025 Privacy scan of the staged diff (no machine paths, user names, keys or licences). Stage
  `src`, the tests, `test/tutorialDerived`, `test/known-defects.md` and `F/`; commit as the
  maintainer without a co-author; do not push.

## Dependencies

- T001-T003 first.
- US1 (T004-T006) before US2 and US3, which share the block T005 rewrites.
- US4 (T011-T012) is independent of US1-US3, but its last section needs T005.
- Phase 7 after US1-US4.
- US5 (T017-T022) after every source change, because it compares the final code.
- Phase 9 last.

## Parallel execution

- T001 ‖ T002.
- T006 (callers) ‖ T007 (test writing).
- T011 (new test) can be written while T005-T010 run.
- T017-T018 (shim) can be built while coverage (T015) runs.
- The two suite halves of T019 run in parallel.

## Implementation strategy

MVP = US1 (the option meanings and the switched callers): it fixes the wrong-result defect with the
widest reach. US2-US4 complete the defect list. US5 gives the maintainer the downstream answer
before anything is committed.
