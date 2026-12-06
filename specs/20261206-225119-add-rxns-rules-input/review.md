# Review: addMultipleReactions rules input; addReaction coefficients and subsystems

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

# Part 2: addReaction (US3-US5, added 2026-12-06)

## Impact

| Call | Before (base branch) | After |
|---|---|---|
| new reaction, `metaboliteList` without `stoichCoeffList` (or with `[]`) | error "Index exceeds array bounds." | -1 for every metabolite, as documented |
| existing reaction, `metaboliteList` without coefficients | old coefficients paired by position (R1 a -> b with `{b,a}` became b -> a; with `{a,c}` became a -> c), or the index error when the lengths differ | error `COBRA:addReaction:missingStoichCoeffs`, model not changed (maintainer, 2026-12-06) |
| existing reaction, coefficients or formula given | unchanged | unchanged |
| existing reaction changed without `subSystem` | its subsystem replaced by `{''}` (a text entry also became a cell) | kept exactly |
| `subSystem` given; new reaction without `subSystem` | as given; `{''}` | unchanged |
| `rxnIDexists` | the position of the identical reaction (help said ID) | the same value; the help now says position |
| deprecated positional signature | requires coefficients ("Missing stoichiometry information") | unchanged |

The help of `addReaction` now states each of these rules: `metaboliteList`, `stoichCoeffList` (-1
for a new reaction; required to change an existing reaction's metabolites, with the error ID),
`subSystem`, the `.subSystems` and `.subSystem` model fields, and `rxnIDexists`. There is a dated
NOTE with the before and after.

## Verification

- **Test first** (`verification/test-first-addReaction.txt`): the new `testAddReaction` stops at
  its first call with the base branch's function. The base code's behaviour for the later sections
  is recorded there (research R7, R7b).
- **New code**: `testAddReaction` and `testBatchAddition` pass.
- **Coverage** (`verification/coverage-addReaction.jsonl`): 141/188 lines of addReaction. All
  changed code lines are covered (266-278 and 348-349). The uncovered lines are paths the change
  does not touch:
  - the deprecated positional signature (148-173) and its parse errors (248-256);
  - the error for an ID that is already a variable (188);
  - the read of the legacy `subSystem` field (213), which has no effect on the result (see the
    help);
  - the "No stoichiometry" error (281);
  - the creation of missing `rxnNames` and `subSystems` fields (336-345);
  - the merging of repeated metabolites (359-372);
  - printLevel output (387, 439);
  - the `geneNameList` translation call (402);
  - the choice among several identical reactions (415);
  - an internal catch (433-434).
- **Callers** (`verification/callers-addReaction.txt`): every verified test that calls
  addReaction, directly or through a model-building helper: 37 tests, 35 passed and 2 skipped for
  requirements (Image Processing Toolbox; IBM CPLEX). None failed.
- **Help**: besides the three rules, the `reactionFormula` entry now says what the code does. For
  a new reaction, giving both a formula and a metabolite list stops with an error; for an existing
  reaction, the formula takes precedence. Before, the help said both must never be given. The test
  asserts both cases.

## Decisions

- **An existing reaction changed with a metaboliteList but no coefficients stops** (maintainer,
  2026-12-06: "I prefer the error option for already existing reactions"). A new reaction gets -1,
  as documented.
- **rxnIDexists**: the help is corrected, and the value is kept (research R8: four callers index
  with it).
- **Subsystem**: not written for an existing reaction without `subSystem`, so the entry keeps its
  value and type (research R9).

## Interplay

- #2730 adds a quarantine-only `testAddReaction.m` at the same path. Whichever PR merges second
  gets an add/add conflict: keep this branch's file. The back-fill ledger's blocker for
  addReaction is then removed (15 functions; 28 with addMultipleReactions).
