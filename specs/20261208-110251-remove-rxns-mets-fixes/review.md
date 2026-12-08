# Review: removeRxns constraint options; removeMetabolites removals

Stacked on `20261206-225119-add-rxns-rules-input` (itself on #2733). To be merged after that PR and
#2733, and only if they are approved (maintainer, 2026-12-06).

## Impact

### removeRxns

Example: remove R1. The constraints are `mixed12: v1 + v2 <= 5`, `mixed34: v3 + v4 <= 6`,
`only1: v1 <= 7`, and `empty` (no entry).

| Call | Before (base branch) | After |
|---|---|---|
| default (`'exclusive'`) | removes mixed12, only1, empty (v2 loses its cap) | removes only1, empty; keeps mixed12 as `v2 <= 5` |
| `'inclusive'` | removes only1, empty | removes mixed12, only1, empty |
| 9 call sites that passed `'inclusive'` (now `'exclusive'`) | removes only1, empty | the same (checked on 55 suite calls) |
| `'infeasible'`, `v1 + v2 >= 15`, `v1 >= 7`, `ub = 10` | keeps all; FBA infeasible | removes both; FBA feasible |
| `'legacy'` on a model without `ctrs` | error "Unrecognized field name "ctrs"" | works; logical vector of removed rows |
| `'legacy'`, third output | `{''}` although constraints were removed | the removed `ctrs` |
| `'legacy'` removing every constraint | removes the constraint fields | the same (kept, see Verification) |
| a model with extra variables (`D`) | `D` keeps every row; `verifyModel` reports it | `D` loses the same rows as `C` |
| `metFlag` false | `metRemovedList = {''}` | empty cell |
| no constraint removed, or no `C` | `ctrsRemovedList = {''}` | empty cell |
| unknown `ctrsRemoveMethod` | "Unrecognized function or variable 'bool'" (or nothing, without `C`) | error `COBRA:removeRxns:ctrsRemoveMethod` |

### removeMetabolites

| Call | Before | After |
|---|---|---|
| every metabolite removed, or any removal from a model without reactions | the input model, unchanged; error with two outputs | the reduced model; the removed reactions |
| `removeRxnFlag` false | `rxnRemovedList = []` | empty cell |
| a model with `C` | constraints follow removeRxns' old default | constraints follow its corrected default |

## Verification

- **Test first** (`verification/test-first.txt`, `verification/baselineCheck.m`): both tests stop
  at their first new assertion with the base functions.
- **Coverage** (`verification/coverage.jsonl`): removeRxns 109/109, removeMetabolites 28/28, with
  no exemption.
- **Downstream comparison** (`verification/compare-summary.md`), the maintainer's request:
  - the whole suite was run with the base and fixed functions compared on every call (491 calls);
  - no `src` caller's model output changed;
  - the empty lists' new form affects no caller's result;
  - the 9 switched call sites give the same results.

  One test was caused to fail by the first version of the fix. testConstraintModifciation expects
  `'legacy'` to remove the constraint fields when none is left, as it did through
  `removeCOBRAConstraints`. That behaviour is restored, documented and tested. Every other failure
  is the same on the base code (`verification/classification.txt`).
- **Models with constraints** (`verification/model-scan.txt`): the four whole-body models in
  `test/models/mat`.
  - Removing an ordinary coupled reaction leaves only redundant rows: the same FBA result, old and
    new.
  - Removing a biomass reaction keeps real limits that the old default dropped. The models tried
    were infeasible either way.
- **Callers on the final code** (`verification/callers.txt`): 12 tests, 9 passed, 3 skipped (mosek;
  two full-mode-only XomicsToModel tests), none failed.
- **Registry**: 918 -> 913 (the five removeRxns entries).

## Decisions

- **The code is fixed to the help's meaning** (maintainer, 2026-12-08: "Fix the code then check to
  see if any caller result down stream changes"). The explicit `'inclusive'` callers switch to
  `'exclusive'`, which removes the same rows (research R1).
- **Rows left without any entry are removed by every option** (research R2).
- **`'legacy'` keeps its removal of the constraint fields when `C` is empty**. Found by the suite;
  Principle II.
- **The `D` defect**, found on 2026-12-08 while checking the base, is fixed in the same block
  (research R3).
- **The submodules** (`tutorials`, `papers`) are not edited (research R8). Their `'inclusive'` calls
  now remove more constraints on models with `C`, and their `'infeasible'` calls get the corrected
  option.

## Interplay

- **#2730 (blocker-fixes-two, on hold)** adds a quarantine-only `testRemoveMetabolites.m`, and its
  own entries in `testRemoveRxns.m`. Whichever PR merges second gets conflicts in these two files:
  keep this branch's files, which fix and test every recorded defect.
- **The back-fill ledger**: once this PR is merged, the blockers `removeRxns` and
  `removeMetabolites` are removed, which frees 23 blocked functions.
