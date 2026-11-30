# Review: Duplicate reaction IDs

## Impact per function

| Function | Without duplicate IDs | With a duplicated ID |
|---|---|---|
| `findRxnIDs` | unchanged output; one ID is looked up with `strcmp` (0.76x develop's time), a list with `ismember` plus one check (2.2x) | every position of the ID, in its place; warning; second output `listIndex` |
| `changeRxnBounds` | unchanged | every copy gets the name's value and bound type; warning |
| `removeRxns` | unchanged (same matching code, then a check) | every copy removed; warning |
| `verifyModel` | unchanged; new option off by default | with `checkDuplicateRxns`, `results.Errors.duplicateRxns` and `simpleCheck` false |
| `addMultipleReactions` | unchanged | existing or repeated IDs skipped with a warning; options and stoichiometry stay aligned |
| `checkDuplicateRxn` (FR-013) | unchanged | removes the duplicate by position, so the kept copy stays when both share an ID |

On the 2026-11-27 example, FBA after `changeRxnBounds(model, 'R1', 0, 'b')` gives an objective of
5 on develop and 0 with the change (`verification/knockout-example.txt`).

## Verification

- **Test first.** The five tests of the first change fail with develop's five functions on the path
  (`runFeatureTests`), and pass with the change. testCheckDuplicateRxn's new section fails with
  develop's `checkDuplicateRxn`.
- **Coverage** (`verification/coverage.jsonl`):

  | Function | Lines covered | Uncovered lines |
  |---|---|---|
  | findRxnIDs | 37/37 | none |
  | changeRxnBounds | 53/53 | none |
  | removeRxns | 70/105 | the constraint options with known defects, listed as exemptions |
  | verifyModel | 129/140 | the lines of the recorded defects |
  | addMultipleReactions | 86/110 | lines 244-263, the grRules/rxnGeneMat update of a `rules` input (the separate line-222 defect); error branches of the legacy test; line 171 (the new cosmetic defect) |
  | checkDuplicateRxn | 92/98 | the recorded `'rxnAbbr'` and `'FR'` defects |

  Every changed line is covered, except line 171 of `addMultipleReactions`, which belongs to the
  new cosmetic defect.
- **Full suite.** 1,176 tests (`verification/suite-summary.md`). Two failures were caused by the
  feature, and the maintainer approved a fix for each. Four failures are pre-existing, and three
  tests were killed by the session limit but pass alone. Only testMergeTwoModels and
  testTest4HumanFctExt met a duplicate ID, besides this feature's own tests.
- **Shipped models.** One of 43 has duplicated reaction IDs, `ME_matrix_GlcAer_WT`
  (`verification/model-scan.txt`).

## Decisions and deviations

- **SC-004 amended after measurement.** The full-list look-up is 2.2x develop's time, not at
  most 2x. A single ID is now faster than on develop.
- **New test files.** `testRemoveRxns` was written under the input-level rule of III-Defects. It
  records the five constraint-option defects found by the back-fill
  (20261113-142115-test-backfill-tiers), with their source lines moved, and does not assert those
  options.
- **testBatchAddition.** It gained the standard "Function under test" and "Known defects"
  sections for the new cosmetic defect, so the registry reads it.
- **Registry.** `test/known-defects.md` was regenerated: 913 -> 919 on this branch (the five
  removeRxns entries, the new cosmetic entry, and moved line numbers of verifyModel and
  checkDuplicateRxn).

## Interplay with the unmerged branch 20261125-161147-blocker-fixes-two

- **testRemoveRxns.m.** That branch adds a quarantine-only `testRemoveRxns.m` (the same five
  defects, no assertions). Whichever branch merges second gets an add/add conflict: keep this
  branch's file, which asserts the parts without defects.
- **testAddMultipleReactions.m.** That branch's quarantine file records "Reaction IDs already in
  the model, or repeated in rxnIDs, are added a second time". Once this branch is merged, that
  entry is fixed and must be removed (III-Defects re-check), and the back-fill ledger's blocker for
  `addMultipleReactions` drops that defect.
- **test/known-defects.md** is generated: regenerate it after the merge rather than resolving it
  by hand.

## Follow-ups (not in this feature)

- About 40 callers of `findRxnIDs` pair its output with their input by position. On a model with
  duplicate IDs they now stop with a size error (or, in a few cases, pair numbers wrongly) where
  they used the first copy before. The suite shows no such case in the tests.
- 21 other callers remove reactions chosen by position through their IDs
  (`removeRxns(model, model.rxns(index))`). This is safe while IDs are unique. A positional form of
  `removeRxns` would make them safe for duplicates too.
- `addMultipleReactions` line 222 (`model.rules` instead of `newmodel.rules`) is a separate branch.
- `addMultipleReactions` line 171 (matrix-shaped option message) is a cosmetic defect, recorded.
