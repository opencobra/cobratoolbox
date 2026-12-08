# Implementation receipt — 20261130-122828-duplicate-rxn-ids

## Prompt

Maintainer, 2026-11-30:

- On the downstream behaviour: "For the down stream functionality I want findRxnIDs to find both
  IDs if there are duplications and throughs a message or warning saying that there are duplicate
  versions of this reaction in the model. changeRxnBounds, removeRxns ... I want these functions to
  do the operation on all duplications of that reaction and then throw a warning ... Verify model :
  we can add the reaction duplication check as another Optional Input. Also add an error to the
  additional error field in the results which indicates if the model has duplicated reactions."
- On the PR: "Another seperate PR for the current change in the COBRA Toolbox behaiviour for the
  duplicate reactions".
- On findRxnIDs' output: "Lets set it up to the possible vector with more than one element if
  there are more than one instant of that reaction. And then run the tests and see if any
  breaks." and "Also do this with speckit".
- After the suite results: "I agree with this: My proposal: fix checkDuplicateRxn so it removes
  the extra copy by position. ... I also agree with the second fix. So from now on the findRxnID
  might output a vector?" and "So how would findRxnIDs behave when we input a list of reaction
  IDs?"

## Final response

Committed on `20261130-122828-duplicate-rxn-ids` (not pushed). Both fixes you approved are in, and no test fails because of this change any more.

**The two fixes:**
- **`checkDuplicateRxn`** now removes a duplicate by position: the copy to remove gets a temporary unique ID first, so the copy it keeps stays even when both share the ID. `testMergeTwoModels` passes again, and a new section in `testCheckDuplicateRxn` covers this case (it fails with develop's version). The `'rxnAbbr'` method gives the same result as on develop.
- **`testTest4HumanFctExt`**'s reference counts are updated (results of 1000: 130 → 131; results of 2000: 2 → 1), with the three reasons in a comment.

**Final results:**
- **Suite:** of 1,176 tests, the only failures left are four that fail the same way on develop (two of them need the network). The other tests of `checkDuplicateRxn`'s callers pass, or are skipped for requirements as before.
- **Coverage:** all changed lines are covered. `findRxnIDs` and `changeRxnBounds` are fully covered. The lines that stay uncovered belong to recorded defects.
- **PR description:** `specs/20261130-122828-duplicate-rxn-ids/pr-note.md` explains each change in plain language, with the code before and after. It includes:
  - the knock-out example (FBA objective 5 on develop, 0 now);
  - the LP view of it;
  - the interface change of `findRxnIDs` and how to adapt;
  - the suite results, including the `test4HumanFctExt` table;
  - the one shipped model with duplicate IDs (`ME_matrix_GlcAer_WT`).

**Things to know:**
- `blocker-fixes-two` also adds a `testRemoveRxns.m` (quarantine only). Whichever branch merges second will have a conflict there; keep this branch's version.
- After this merges, `blocker-fixes-two`'s `testAddMultipleReactions` entry about duplicate IDs is fixed and must be removed. Both points are in `review.md`.
- I found one more small defect in `addMultipleReactions` (line 171): an option given as a matrix stops with "Formatted arguments must be scalar." instead of its message. It is recorded as cosmetic, not fixed.

**Still open from before:**
- the codecov PR to open (text ready);
- the `addMultipleReactions` line 222 fix (its own branch, once you agree);
- `readSimPhenyCMPD`;
- the `removeRxns` help-versus-code question;
- the uncommitted `pr-note.md` of `blocker-fixes-two`.

When you want it pushed, say so. After that, the PR can be opened here: [compare link to the fork, redacted: personal data]

## Diff summary

- **src**, each with a dated NOTE:
  - `findRxnIDs.m`: every position of a duplicated ID, a warning, and the second output `listIndex`; `strcmp` for one ID;
  - `changeRxnBounds.m`: every copy, warning;
  - `removeRxns.m`: every copy, warning;
  - `verifyModel.m`: option `checkDuplicateRxns`;
  - `addMultipleReactions.m`: skips existing and repeated IDs and keeps the options aligned; this replaces the unreachable recovery branch;
  - `checkDuplicateRxn.m`: removal by position.
- **test/verifiedTests:**
  - `testFindRxnIDs`, `testChangeRxnBounds` and `testVerifyModel`: new sections. `testVerifyModel`'s defect line numbers moved with the source.
  - `testRemoveRxns`: new. It records five defects from the back-fill and asserts the parts without defects.
  - `testBatchAddition`: the vacuous duplicate assertions rewritten, new sections, a header with "Function under test" and one new cosmetic defect.
  - `testCheckDuplicateRxn`: a new section, and the line numbers moved.
  - `testTest4HumanFctExt`: two reference counts, with their reasons.
- **test/known-defects.md:** regenerated, 913 -> 919.
- **specs/20261130-122828-duplicate-rxn-ids:**
  - spec, plan, research, data-model, contracts, quickstart, tasks, checklist;
  - `review.md` and `pr-note.md`;
  - `verification/`: baseline extraction, model scan and its result, timing and its result, the knock-out example, the feature-test runner, the suite runner and its summariser, the suite results and summary, the `test4HumanFctExt` comparison, the coverage list and records;
  - this receipt.
- **.specify/feature.json:** not changed. The commit pointed it to this feature at first; that change was dropped when the branch was rebased onto develop, because every feature branch edits this line and so conflicts with the others.

## Tests

- **The six functions' tests**, with coverage (`verification/coverage.jsonl`), all pass:

  | Function | Lines covered |
  |---|---|
  | findRxnIDs | 37/37 |
  | changeRxnBounds | 53/53 |
  | removeRxns | 70/105 |
  | verifyModel | 129/140 |
  | addMultipleReactions | 86/110 |
  | checkDuplicateRxn | 92/98 |

  The uncovered lines are recorded defects or legacy branches, listed in `review.md`.
- **Test first:** each test fails with develop's versions of the functions on the path.
- **Full suite:** 1,176 tests, with 1,137 passed, 30 skipped, 6 failed and 3 killed. The rerun with
  develop's functions classified the failures:
  - two were caused by the feature (testMergeTwoModels, testTest4HumanFctExt); both are fixed and
    approved, and pass on rerun;
  - four are pre-existing;
  - the three killed tests pass alone.
- **Timing** (Recon3DModel_301): one ID 0.76x develop's time, the full list 2.2x. SC-004 was
  amended accordingly.
- **Model scan:** 43 models, one with duplicates (`ME_matrix_GlcAer_WT`).

## Unresolved issues

- About 40 position-dependent callers of `findRxnIDs`, and 21 callers that remove reactions picked
  by position through their IDs. Neither group is affected while IDs are unique, and no test shows
  a problem. This is a follow-up for the maintainer.
- `addMultipleReactions` line 222 (`model.rules`) is a separate branch. Line 171 is a cosmetic
  defect, recorded.
- Merge interplay with 20261125-161147-blocker-fixes-two (`testRemoveRxns.m`, and the
  `testAddMultipleReactions.m` entry): see `review.md`.
