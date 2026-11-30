# Research: Duplicate reaction IDs

## R1. Is a duplicate reaction ID allowed by the model definition?

- **Finding**: `src/base/io/definitions/COBRA_structure_fields.tab` defines `rxns` as a column cell
  array of non-empty strings, "Identifiers for the reactions". It does not check uniqueness, so
  `verifyModel` accepts duplicates (verified 2026-11-27).
- **Decision**: make the check optional in `verifyModel` (`checkDuplicateRxns`, default false).
  Do not change the field definition.
- **Rationale**: changing the definition would make every `verifyModel` call reject such models.
  The maintainer asked for an optional input.
- **Alternatives considered**: a uniqueness rule in the field definition (breaking); a warning
  without an error entry (not what the maintainer asked for).

## R2. Output shape of findRxnIDs when it expands

- **Finding**: today the output has the shape of `rxnList` (`ismember`). Among the callers,
  `[findRxnIDs(...), findMetIDs(...), findGeneIDs(...)]` (surfNet) concatenates horizontally, and
  most index model vectors, where the shape does not matter.
- **Decision**: a row when `rxnList` is a row with more than one element, otherwise a column (a
  single ID or a column list). This is the same rule as MATLAB's `find` on a vector.
- **Alternatives considered**: always a column (would change a row list's orientation); a cell per
  ID (changes the type for every caller).

## R3. How changeRxnBounds keeps the per-reaction values aligned

- **Decision**: a second output `listIndex` from `findRxnIDs`, and `value(listIndex)` /
  `boundType(listIndex)`.
- **Rationale**: the matching stays in one place. Repeated names in the list keep today's order of
  assignment, so the last one wins.
- **Alternatives considered**: `ismember(model.rxns, rxnNameList)` in `changeRxnBounds`. This would
  change which value wins for a name listed twice.

## R4. addMultipleReactions: skip or error

- **History**: d3f04223c6 (2018) raised an error on duplicates. 9fd8de21ea (2020) added a recovery
  branch ("try to recover rather than fail ungracefully"). 7a46257609 (2021) converted errors to
  warnings. The recovery branch is unreachable and wrong (spec, Problem).
- **Decision**: skip with a warning, as proposed to the maintainer on 2026-11-27 (no objection).
- **testBatchAddition**: its duplicate assertions pass only because `model` lacks the metabolites.
  They are rewritten to call on `modelBatch` and assert the skip and warning.

## R5. Classifying failures against develop without a checkout

- **Finding**: `initCobraToolbox` saves the path (`pathdef`), so a second toolbox tree or worktree
  initialised on the same machine would change the user's saved path.
- **Decision**: put the develop versions of the five files in a folder first on the path for the
  rerun. MATLAB resolves the first function of a name on the path, so develop's code runs.
- **Alternatives considered**: a git worktree (changes the saved path); a branch switch in the main
  tree (disturbs the user's working tree during a long run).

## R6. Suite run resources

- **Finding**: 31G total, 11G free, two user MATLAB sessions open. 1,175 test files.
- **Decision**: two sessions with 5G each. Killed tests are rerun alone with 10G.
