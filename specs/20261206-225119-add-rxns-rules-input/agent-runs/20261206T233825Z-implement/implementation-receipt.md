# Implementation receipt — 20261206-225119-add-rxns-rules-input (part 2: addReaction)

## Prompt

Maintainer, 2026-12-06:

- "lets also do another fix on this same branch". Answer to the question of which fix: "addReaction
  (Recommended)".
- "give me more examples of 1"
- "I prefer the error option for already existing reactions"
- "great implement it and dont forget to make sure the documentation explains the exact
  functionlity /speckit-implement"

## Final response

I've fixed the three `addReaction` defects and committed them on `20261206-225119-add-rxns-rules-input`, after the `addMultipleReactions` commit; I haven't pushed.

**What changed**
- **A new reaction from a metabolite list without coefficients** now gets -1 for every metabolite, as the help promised. Before, it stopped with an index error.
- **Changing an existing reaction's metabolites without coefficients** now stops with `COBRA:addReaction:missingStoichCoeffs` and leaves the model unchanged, as you chose. Before, it silently reused the old coefficients by position (`R1: a → b` with `{b, a}` became `b → a`), or crashed when the lists differed in length.
- **Changing a bound, formula or other property of an existing reaction** now keeps its subsystem exactly, whether it's stored as a cell or as text. An explicit `subSystem` still replaces it.
- **`rxnIDexists`**: the help now says it holds a position, which is what it has always returned and how four toolbox functions use it.

**Documentation**

The help of `addReaction` now states the exact behaviour:
- `metaboliteList`: metabolites not in the model are added.
- `stoichCoeffList`: -1 for a new reaction; required when changing an existing reaction's metabolites, with the error identifier.
- `subSystem`: kept for an existing reaction unless given.
- The `.subSystems` and `.subSystem` model fields.
- `rxnIDexists`.

While checking it, I found the existing `reactionFormula` entry was wrong as well. It said a formula and a metabolite list must never both be given, but for an existing reaction the code accepts both and uses the formula. I corrected it, and the test now checks both cases. A dated NOTE lists every change, before and after.

**Tests**
- The new `testAddReaction.m` needs no solver. It fails on the previous code at its first call and passes now.
- Every changed line is covered (141 of 188 lines of `addReaction`). The uncovered lines are older paths this change doesn't touch, listed in `review.md`.
- All 37 verified tests that use `addReaction`, directly or through a model-building helper: 35 pass, and 2 are skipped because they need the Image Processing Toolbox or CPLEX. None fail.
- `testBatchAddition` still passes, and the defect registry is unchanged (918).

**PR:** `pr-note.md` now covers both functions, with the before/after examples and code. It still opens with the merge-order note (after #2733, if approved). #2730 adds a placeholder `testAddReaction.m` at the same path, so whichever PR merges second needs to keep this branch's file; that's noted in the PR and in `review.md`.

**For the back-fill:** once #2733 and this PR are merged, `addReaction` and `addMultipleReactions` have no recorded defects left, which frees 28 blocked functions. Next in line are `removeRxns`, which needs your decision on `'exclusive'` versus `'inclusive'`, and `removeMetabolites`.

When you want it pushed, say so and I'll give you the PR link.

## Diff summary

- `src/reconstruction/refinement/addReaction.m` (CRLF kept):
  - after the options are read, a metaboliteList without coefficients gives -1 for a new reaction
    and the error `COBRA:addReaction:missingStoichCoeffs` for an existing one;
  - the subsystem is written only for a new reaction or when `subSystem` is given;
  - help: `.subSystems`, `.subSystem`, `metaboliteList`, `stoichCoeffList`, `reactionFormula`,
    `subSystem` and `rxnIDexists` state the exact behaviour; a dated NOTE.
- `test/verifiedTests/reconstruction/testRefinement/testAddReaction.m`: new.
- `specs/20261206-225119-add-rxns-rules-input/`:
  - spec (US3-US5, FR-009 to FR-012, SC-005), plan, research (R7-R10), tasks (T014-T023);
  - `review.md` and `pr-note.md` (part 2);
  - `verification/`: the baseline script extended, test-first, coverage and callers for
    addReaction;
  - this receipt.
- `test/known-defects.md`: regenerated, unchanged (918).

## Tests

- **Test first** (`verification/test-first-addReaction.txt`): with the base branch's addReaction,
  testAddReaction stops at line 39 ("Index exceeds array bounds."). The base code's results for the
  later sections are recorded there.
- **New code**: testAddReaction and testBatchAddition pass.
- **Coverage** (`verification/coverage-addReaction.jsonl`): 141/188 lines. Changed code lines
  266-278 and 348-349 are covered.
- **Callers** (`verification/callers-addReaction.txt`): 37 tests; 35 passed, 2 skipped (Image
  Processing Toolbox, IBM CPLEX).

## Unresolved issues

- The PR is stacked on #2733 and must be merged after it, if it is approved.
- An add/add conflict with #2730 on `testAddReaction.m` (keep this branch's file), and #2730's
  addMultipleReactions quarantine entries must be removed after the merge (review.md).
- The deprecated positional signature gives a misleading message ("No stoichiometry found!") for
  `addReaction(m, id, {mets}, [])`. This is not fixed here (research R7b).
