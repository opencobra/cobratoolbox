# Review: addMultipleReactions keeps grRules and rxnGeneMat consistent with a rules input

Stacked on the duplicate-reaction-IDs branch (PR #2733). To be merged after #2733, and only if
#2733 is approved (maintainer, 2026-12-06).

## Impact

| Call | Before (base branch) | After |
|---|---|---|
| `'rules'` that refer to the model's genes | new reactions' grRules `''`, rxnGeneMat rows 0 | grRules = the rule with gene names; rxnGeneMat rows mark the rule's genes |
| `'rules'` with `'genes'` | rules translated correctly; grRules `''`, rxnGeneMat rows 0 | grRules and rxnGeneMat follow the translated rules, including new genes |
| `'rules'` on a model without `rules` | error "Unrecognized field name "rules"" | works; the three fields agree |
| `'grRules'` input, or no gene rule | unchanged | unchanged |
| model without `grRules` / `rxnGeneMat` | not created | not created (maintainer, 2026-12-06) |
| a matrix-shaped option | "Formatted arguments must be scalar." | "The supplied field lb has dimension 3x2. But should be a 3x1 vector" |

**Consequence for analyses**: `deleteModelGenes` selects the reactions to test from `rxnGeneMat`.
In the knock-out example (`verification/knockout.txt`), deleting g1 used to constrain only R1,
and FBA gave 1000 before and after. It now constrains R1 and N1, and FBA drops to 0.

**Who is affected**: no `src` function passes `'rules'` to `addMultipleReactions`; only users'
scripts do. The 14 `src` callers use `grRules` or no gene rule, and their path is unchanged.

## Verification

- **Test first** (`verification/test-first.txt`): with the base branch's function,
  `testBatchAddition` fails at its first new assertion, and the line-171 trigger gives "Formatted
  arguments must be scalar."
- **New code**: `testBatchAddition` passes.
- **Coverage** (`verification/coverage.jsonl`): 106/110 lines (the base branch had 86/110). All
  changed lines are covered, and so is line 271, which converts a dense `rxnGeneMat` to sparse and
  is reachable only since this fix. The uncovered lines are input checks this feature does not
  touch:
  - 109 (`rxnIDs` not a cell array);
  - 113 (a repeated metabolite);
  - 174-175 (an excluded field).
- **Callers** (`verification/callers.txt`): testGenerateRules, testMergeTwoModels,
  testUpdateGenes, testSetFeedingFastingConstraints and testBiomassPrecursorCheck pass.
  testFastFVA is skipped (it needs IBM CPLEX), as in every run on this machine.
- **Registry**: `test/known-defects.md` was regenerated, 919 -> 918 (the line-171 entry).
  `testBatchAddition`'s header now records "None found.".

## Decisions

- **Stacked on #2733**: both PRs change `addMultipleReactions`, and the back-fill needs all the
  fixes together (maintainer, 2026-12-06).
- **Missing `grRules` / `rxnGeneMat`**: not created (research R4).
- **The line-171 message fix** is included (maintainer, 2026-12-06).
- **The knock-out is asserted without a solver** (constrained reactions and bounds), so
  `testBatchAddition` keeps its requirements. The FBA comparison is recorded as evidence.

## Interplay with other branches

- **#2730 (blocker-fixes-two, on hold)** adds a quarantine-only `testAddMultipleReactions.m` that
  records three defects of `addMultipleReactions`:
  - reaction IDs added a second time (fixed by #2733);
  - a rules input leaving grRules and rxnGeneMat empty (fixed here);
  - a rules input on a model without a rules field (fixed here).

  Once #2733 and this PR are merged, all three are fixed. That file must then lose these entries
  (III-Defects re-check), and it can become a full test. The back-fill ledger's blocker for
  `addMultipleReactions` is then removed, which frees 13 blocked functions; 28 together with
  addReaction.
- If #2733 is rejected, this change can be rebased onto `develop`. The fix itself does not depend
  on the duplicate handling, but the two edit neighbouring lines.
