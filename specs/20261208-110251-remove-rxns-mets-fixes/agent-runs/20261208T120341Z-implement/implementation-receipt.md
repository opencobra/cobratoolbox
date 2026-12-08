# Implementation receipt — 20261208-110251-remove-rxns-mets-fixes

## Prompt

Maintainer, 2026-12-08:

- "lets do removeRxns and removeMetabolites next"
- After the question of whether the help or the code of `ctrsRemoveMethod` is wrong: "from language
  meaning aspect what do you think exclusive vs inclusive mean? and if they were used for the right
  meaning", then "Fix the code then check to see if any caller result down stream changes".
- `/speckit-implement`

## Final response

The fixes are done and verified. **No caller's result changes in the test suite.** On whole-body
models, the new default only matters when a biomass reaction is removed, and those models were
infeasible either way in the cases tried. Nothing is committed until the maintainer has seen this
report (FR-015).

- **Suite comparison**: 491 calls, old and fixed code on the same inputs.
  - No `src` caller's model output changed.
  - The empty lists' new form changes no caller's result.
  - The 9 switched call sites give the same results (55 calls).
- **One regression, found and fixed**: `'legacy'` again removes the constraint fields when no
  constraint is left (testConstraintModifciation).
- **Other failures**: all are the same on the base code.
- **Whole-body models**:
  - removing an ordinary coupled reaction leaves only redundant rows, and gives the same FBA result;
  - removing a biomass reaction keeps limits the old default dropped; the models tried were
    infeasible either way.
- **Coverage**: removeRxns 109/109, removeMetabolites 28/28.
- **Registry**: 918 -> 913.

## Diff summary

- `src/reconstruction/refinement/removeRxns.m`:
  - the constraint block is rewritten (row masks; the four options; `'infeasible'` tested with the
    kept reactions and extra variables; one removal through removeFieldEntriesForType, which
    includes `D`; `'legacy'` removes the fields when `C` is empty);
  - an option check, the empty lists, the help, and a dated NOTE.
- `src/reconstruction/refinement/removeMetabolites.m` (CRLF kept): the early return is removed, the
  empty list is a cell, and the help has a dated NOTE.
- 7 `src` callers and 2 `test/tutorialDerived` scripts: `'inclusive'` -> `'exclusive'`.
- `test/verifiedTests/reconstruction/testRefinement/testRemoveRxns.m`: the header, and three new
  sections.
- `test/verifiedTests/reconstruction/testRefinement/testRemoveMetabolites.m`: new.
- `test/known-defects.md`: regenerated.
- `specs/20261208-110251-remove-rxns-mets-fixes/`: spec, plan, research, data model, contract,
  quickstart, tasks, review, PR note, verification tools and records, and this receipt.

## Tests

- **Test first** (`verification/test-first.txt`): testRemoveRxns stops at line 178, and
  testRemoveMetabolites at line 99, with the base functions.
- **Coverage** (`verification/coverage.jsonl`): 109/109 and 28/28.
- **Comparison run** (`verification/compare-summary.md`, `calls.tsv`, `suite-results.tsv`):
  - 1,180 files: 1,141 passed, 30 skipped, 6 failed, 3 killed;
  - classification in `verification/classification.txt`.
- **Coupled models** (`verification/model-scan.txt`).
- **Callers on the final code** (`verification/callers.txt`): 9 passed, 3 skipped, 0 failed.

## Unresolved issues

- The PR is stacked on the add-rxns-rules-input PR and #2733, and must be merged after them, if they
  are approved.
- #2730 conflicts on `testRemoveRxns.m` and `testRemoveMetabolites.m`: keep this branch's files.
- The `tutorials` and `papers` submodules still pass `'inclusive'` (and `'infeasible'`); their
  behaviour changes. The PR lists them.
- Rows with 3+ entries in the whole-body models (about 2,430 per model) were not analysed row by
  row.
- The XomicsToModel full-mode tests (the main `'infeasible'` callers) skip themselves outside the
  full mode, and were not run.
