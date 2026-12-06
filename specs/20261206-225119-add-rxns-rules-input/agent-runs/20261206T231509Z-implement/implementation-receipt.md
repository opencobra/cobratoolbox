# Implementation receipt — 20261206-225119-add-rxns-rules-input

## Prompt

Maintainer, 2026-12-06:

- "lets start with this one: Two defects of addMultipleReactions remain. One of them is the "line
  222" fix I proposed earlier; it is still waiting for your go-ahead."
- "walk me through the problem and what I should decide"
- "Yes so the thing is that we are making seperate PRs. but in reality since the tests depend on
  all the fixes to be free we cannot truly isolate each PR. so we have to make each PR on top of
  the previous one and put a comment to show that this should be merged after the previous one and
  on the condition that the previous fix is approved. So with this rationale lets go with build on
  top of the previous fix. for 2: go with your recommendation. also do the optional fix"
- `/speckit-implement`

## Final response

I've fixed both `addMultipleReactions` defects and the optional message fix. They're committed on `20261206-225119-add-rxns-rules-input`, on top of the duplicate-IDs branch; I haven't pushed.

**What changed**
- **With a `rules` input, the new reactions' `grRules` and `rxnGeneMat` now follow their rules.** I corrected three references to the input model (`model`) that should point to the model being built (`newmodel`).
- **A model without a `rules` field** no longer stops with an error.
- **A matrix-shaped option** now stops with "…has dimension 3x2. But should be a 3x1 vector" instead of "Formatted arguments must be scalar."
- **`grRules` and `rxnGeneMat` are only updated when the model has them**, as you decided.

**The knock-out example, before and after:**

| | before | after |
|---|---|---|
| N1's grRule / `rxnGeneMat` row | empty / 0 | `g1` / 1 |
| deleting `g1` constrains | R1 | R1 and N1 |
| FBA with `g1` deleted | 1000 | 0 |

**Tests**
- The new sections in `testBatchAddition` fail with #2733's version of the function and pass now. They need no solver.
- Coverage of `addMultipleReactions` is 106 of 110 lines, up from 86. Every changed line is covered. The 4 uncovered lines are input checks this change doesn't touch.
- The other tests that call the function pass: testGenerateRules, testMergeTwoModels, testUpdateGenes, testSetFeedingFastingConstraints and testBiomassPrecursorCheck. testFastFVA is skipped because it needs CPLEX, as always on this machine.
- The defect registry drops from 919 to 918 entries (the message defect).

**PR:** the description is in `specs/20261206-225119-add-rxns-rules-input/pr-note.md`. It opens with the merge-order note you asked for: merge after #2733, and only if #2733 is approved. When you say push, I'll push the branch and give you the link.

**For the back-fill:** once #2733 and this PR are merged, all three recorded `addMultipleReactions` defects are fixed. The quarantine test in #2730 then needs those entries removed, and 13 blocked functions become testable (28 once `addReaction` is fixed too). The natural next batch is `addReaction`, stacked on this one.

## Diff summary

- `src/reconstruction/refinement/addMultipleReactions.m`:
  - in the grRules and rxnGeneMat update block, `model.rules` -> `newmodel.rules` in
    `rulesToUpdate`, grRules built from `newmodel.rules`, and `model.genes` -> `newmodel.genes`;
  - line 181 (formerly 171): the two dimensions are passed separately;
  - a dated NOTE.
- `test/verifiedTests/reconstruction/testModelManipulation/testBatchAddition.m`:
  - two new sections (rules input, knock-out, option message);
  - header: Purpose, Authors, and "Known defects documented: None found." (the line-171 entry is
    fixed).
- `test/known-defects.md`: regenerated, 919 -> 918.
- `specs/20261206-225119-add-rxns-rules-input/`:
  - spec, plan, research, quickstart, tasks, checklist, `review.md`, `pr-note.md`;
  - `verification/`: baseline script, runner, knock-out example, test-first, knock-out results,
    coverage, callers;
  - this receipt.
- `.specify/feature.json` is not committed.

## Tests

- **Test first** (`verification/test-first.txt`): testBatchAddition fails at line 254 with the base
  branch's function; the line-171 trigger gives "Formatted arguments must be scalar."
- **New code**: testBatchAddition passes.
- **Knock-out** (`verification/knockout.txt`): constrained reactions R1 -> R1 and N1; FBA with g1
  deleted 1000 -> 0.
- **Coverage** (`verification/coverage.jsonl`): 106/110 lines. The uncovered lines 109, 113 and
  174-175 are untouched input checks.
- **Callers** (`verification/callers.txt`): five pass; testFastFVA is skipped (IBM CPLEX).

## Unresolved issues

- The PR is stacked on #2733 and must be merged after it, if it is approved.
- #2730's quarantine test `testAddMultipleReactions.m` must lose its three addMultipleReactions
  entries once #2733 and this PR are merged (III-Defects re-check); recorded in review.md.
