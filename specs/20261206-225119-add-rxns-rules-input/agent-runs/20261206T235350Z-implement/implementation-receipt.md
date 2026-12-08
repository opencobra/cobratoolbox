# Implementation receipt — 20261206-225119-add-rxns-rules-input (part 3: full coverage)

## Prompt

Maintainer, 2026-12-06:

- "but in general when we are writing tests we want it to have as highest coverage as possible.
  not just for the change that we have made. when we are improving a test it is always a good
  opportunity to increase its coverage"
- `/speckit-implement`
- Answer to the question about two more addReaction defects found while covering: "Fix both on
  this branch (Recommended)".

## Final response

Both tests on this branch now cover their whole function: **`addReaction` 185 of 185 lines** (it was 141 of 188) and **`addMultipleReactions` 110 of 110** (it was 106). There are no exemptions. It's committed on `20261206-225119-add-rxns-rules-input`; I haven't pushed.

**What the extra coverage tests**
- **`testAddReaction`** now also covers:
  - the old positional signature and its errors;
  - an ID that is already a variable;
  - "No stoichiometry found";
  - creating missing `rxnNames` and `subSystems` fields;
  - a model with only the legacy `subSystem` field, which is left untouched, as the help now says;
  - merging of repeated metabolites, with its warning;
  - gene-name translation;
  - `printLevel` 1 and 2 output;
  - several identical reactions (the first is returned).
- **`testBatchAddition`** now also covers: `rxnIDs` not a cell array, repeated metabolites, and the "Field … is excluded" warning.
- **Both headers** now follow the constitution's format: they declare Tier 2, have a "Coverage exemptions: None" section, and call `prepareTest()` after `cd(fileDir)`. `testBatchAddition` had no `prepareTest` call at all before.

**Two more `addReaction` defects, fixed as you chose**
- **An inconsistent model** (`S` with more rows than `mets`): the append step was wrapped in `try … catch disp('test')`. It printed `test` and returned a corrupted model, with the reaction added to `rxns` and the bounds but not to `S`. The error now stops the call.
- **The old signature with an invalid input**, such as `addReaction(m, 'N1', {'a[c]','b[c]'}, 'x')`: the parse error was swallowed and `'x'` ignored. With my coefficient fix alone, that call would have silently produced -1, -1. It now stops with the parser's error.

Both are in the help's dated NOTE and in the PR, with the code before and after. Valid calls are unchanged. I reran all 38 tests that use these functions: 36 pass, and 2 are skipped because they need the Image Processing Toolbox or CPLEX. None fail.

**One assertion I removed:** after a gene-name translation, I don't check `addReaction`'s gene list. On this base, `changeGeneAssociation` still adds a translated gene twice. That's the defect #2730 fixes, so checking it here would test the wrong function. The comment in the test says this.

I've also saved this as a standing rule: any test I write or touch goes to full coverage of its function, with every uncovered line documented as an exemption.

When you want it pushed, say so and I'll give you the link to open the PR (stacked on #2733).

## Diff summary

- `src/reconstruction/refinement/addReaction.m` (CRLF kept):
  - in the deprecated signature's parse `catch`, the error is rethrown after the invalid-name
    check;
  - the `try ... catch disp('test')` around the column append is removed;
  - two NOTE bullets.
- `test/verifiedTests/reconstruction/testRefinement/testAddReaction.m`:
  - the header gains Tier, Coverage exemptions and Purpose lines, and `prepareTest()` is moved
    after `cd(fileDir)`;
  - six new sections (deprecated signature, inputs that stop, fields created when needed and the
    legacy field, repeated metabolites, gene rules, printLevel, several identical reactions).
- `test/verifiedTests/reconstruction/testModelManipulation/testBatchAddition.m`: the header gains
  Tier and Coverage exemptions, `prepareTest()` is added, and a section covers the input checks and
  excluded fields.
- `specs/20261206-225119-add-rxns-rules-input/`: spec (FR-013, FR-014), tasks (T024-T027),
  `review.md`, `pr-note.md`, the verification records (both coverage files, callers rerun), and
  this receipt.

## Tests

- **Coverage**:
  - addReaction 185/185 (`verification/coverage-addReaction.jsonl`);
  - addMultipleReactions 110/110 (`verification/coverage.jsonl`);
  - no leftovers.
- **Callers** (`verification/callers-addReaction.txt`): 38 tests; 36 passed, 2 skipped (Image
  Processing Toolbox, IBM CPLEX), none failed.
- **Registry**: regenerated, unchanged (918).

## Unresolved issues

- The PR is stacked on #2733 and must be merged after it, if it is approved.
- An add/add conflict with #2730 on `testAddReaction.m` (keep this branch's file).
- The gene list after a translated gene rule depends on changeGeneAssociation's fix in #2730. It is
  not asserted in testAddReaction.
