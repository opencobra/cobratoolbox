# Implementation Plan: addMultipleReactions keeps grRules and rxnGeneMat consistent with a rules input

**Branch**: `20261206-225119-add-rxns-rules-input` (built on `20261130-122828-duplicate-rxn-ids`) | **Date**: 2026-12-06 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/20261206-225119-add-rxns-rules-input/spec.md`

## Summary

Three defects of `addMultipleReactions` are fixed:

1. **A `rules` input now updates the new reactions' `grRules` and `rxnGeneMat`.** The update block
   is corrected in three places:
   - it finds the new rules in `newmodel.rules`, not `model.rules`;
   - it builds the grRules from those rules, not from the grRules that were just reset;
   - it names the genes from `newmodel.genes`, which includes the genes just added.
2. **The same correction removes the error** for a model without a `rules` field.
3. **Line 171 passes the two dimensions separately**, so the intended message appears.

The tests go in `testBatchAddition`, the existing test of `addMultipleReactions` on this base. They
include the knock-out example (FBA 1000 before the fix, 0 after).

The PR is stacked on the duplicate-reaction-IDs PR and says so (maintainer, 2026-12-06).

## Technical Context

**Language/Version**: MATLAB R2025a (toolbox minimum R2016b; no new language features)

**Primary Dependencies**: toolbox functions only (`addGenes`, `generateRules`, `createModel`,
`buildRxnGeneMat`, `deleteModelGenes` in the tests)

**Storage**: N/A

**Testing**: `testBatchAddition` (new sections). Callers' tests: testGenerateRules,
testMergeTwoModels, testUpdateGenes, testFastFVA, testSetFeedingFastingConstraints and
testBiomassPrecursorCheck. Coverage via `run_coverage.sh`.

**Target Platform**: all supported platforms

**Project Type**: MATLAB library

**Performance Goals**: none. The update loop already existed and was unreachable; it runs once per
new reaction with a rule.

**Constraints**:
- Principle II: no interface change.
- LF line endings (`addMultipleReactions.m` and `testBatchAddition.m` are LF).
- The base branch's duplicate handling (`keep` mask, `nGivenRxns`) is unchanged.

**Scale/Scope**: one source file (about 6 lines changed plus a NOTE) and one test file.

## Constitution Check

- **Scientific code quality**: a rule's three views (`rules`, `grRules`, `rxnGeneMat`) become
  consistent for added reactions. No rule's Boolean content changes. Gene deletion
  (`deleteModelGenes` selects candidate reactions from `rxnGeneMat`) now reaches these reactions.
  This is the intended behaviour, stated in the code's own comment.
- **Testing and reproducibility**:
  - test first, on the base branch's code (`verification/extract_baseline.sh`);
  - the three defect triggers, the knock-out example, existing reactions unchanged, and a rule with
    a genes list;
  - coverage of every changed line;
  - the callers' tests.
- **User experience and diagnostics**: the line-171 message appears. No new warning or error.
- **Performance and numerical integrity**: no solver behaviour changes. The tests use FBA with the
  default LP solver.
- **External-solver configuration audit**: N/A.
- **Dependency minimisation**: None (base MATLAB and toolbox functions). The knock-out section
  needs an LP solver, declared with `prepareTest('needsLP', true)`, which `testBatchAddition`
  does not request today. Otherwise the knock-out could be checked without a solver.
  - Decision: check `deleteModelGenes`' constrained reactions and the bounds of the knocked-out
    model, without a solver, so that the test keeps its current requirements. The FBA 1000 -> 0
    comparison is recorded in `verification/` as evidence.
- **Spec-driven scope control**:
  - Edited: `src/reconstruction/refinement/addMultipleReactions.m` and
    `test/verifiedTests/reconstruction/testModelManipulation/testBatchAddition.m`;
  - `test/known-defects.md` is regenerated.
  - Not edited: callers, `addGenes`, `generateRules`.
- **MATLAB coding standards**: warnings visible; no evalc shadowing; no nargin; a dated NOTE
  (VII-E).
- **Parameter-setting fidelity**: N/A.
- **Artifact placement**: Spec Kit records in `specs/20261206-225119-add-rxns-rules-input/`. No
  new fixture. `.specify/feature.json` is not committed.

**Gate result**: pass.

## Design

```matlab
% before (base branch, lines 240-249)
rulesToUpdate = nRxns + find(~cellfun(@isempty, model.rules(nRxns+1:end)));
...
    cGrRules = newmodel.grRules(nRxns+1:end);
    ...
    cGrRules = regexprep(cGrRules,'x\(([0-9]+)\)','${model.genes{str2num($1)}}');
% after
rulesToUpdate = nRxns + find(~cellfun(@isempty, newmodel.rules(nRxns+1:end)));
...
    cGrRules = newmodel.rules(nRxns+1:end);
    ...
    cGrRules = regexprep(cGrRules,'x\(([0-9]+)\)','${newmodel.genes{str2num($1)}}');
```

and line 171:

```matlab
error('The supplied field %s has dimension %ix%i. But should be a %ix1 vector', cfield, size(values,1), size(values,2), nGivenRxns);
```

The `rxnGeneMat` update (lines 252-264) already reads `newmodel.rules`. It is reached once
`rulesToUpdate` is right.

## Design: addReaction (US3-US5, added 2026-12-06)

`src/reconstruction/refinement/addReaction.m` uses CRLF line endings, which are kept.

1. **Coefficients (FR-009).** After the options are read (after line 236):
   ```matlab
   metsGiven = ~any(strcmp(parser.UsingDefaults, 'metaboliteList'));
   coefsGiven = ~any(strcmp(parser.UsingDefaults, 'stoichCoeffList')) && ~isempty(stoichCoeffList);
   if metsGiven && ~coefsGiven && isempty(reactionFormula)
       if oldRxnFlag
           % changing an existing reaction: its old coefficients would be paired with the new
           % list by position, so the coefficients must be given (maintainer, 2026-12-06)
           error('COBRA:addReaction:missingStoichCoeffs', ...
               ['addReaction: %s is already in the model. Give stoichCoeffList with the ', ...
               'metaboliteList (or use reactionFormula) to change its metabolites.'], rxnID);
       end
       % a new reaction: the documented default, every coefficient -1
       stoichCoeffList = -ones(numel(metaboliteList), 1);
   end
   ```
   Before, a new reaction indexed the empty default list and stopped (line 341). An existing
   reaction reused its old coefficients by position (R1, a -> b, with the list `{b, a}` became
   b -> a) or stopped when the lists differed in length. The error is raised before the model is
   changed.
2. **Subsystem (FR-010).** The subsystem is written only when the reaction is new, or when
   `subSystem` is given:
   ```matlab
   % before
   if (isfield(model,'subSystems'))
       model.subSystems{rxnPos,1} = subSystem;
   end
   % after
   if isfield(model,'subSystems') && ~(oldRxnFlag && any(strcmp(parser.UsingDefaults,'subSystem')))
       model.subSystems{rxnPos,1} = subSystem;
   end
   ```
   This keeps the entry exactly, whatever its type. Reading the default from the legacy field
   `subSystem` (lines 183-185) is left as it is: it only matters for a model without
   `subSystems`, where nothing is written.
3. **Help (FR-011).** The OUTPUTS text of `rxnIDexists` says it is the position in `model.rxns` of
   the identical reaction. There is a dated NOTE for all three changes.

**Tests**: a new `test/verifiedTests/reconstruction/testRefinement/testAddReaction.m`. It has a
small `createModel` model and no solver, and covers US3-US5 and the unchanged cases (coefficients
given, formula, explicit subSystem, new reaction). The callers' tests of addReaction are run (T021).

## Project Structure

```text
specs/20261206-225119-add-rxns-rules-input/
├── spec.md, plan.md, research.md, quickstart.md, tasks.md
├── checklists/requirements.md
└── verification/   # baseline script, test-first, coverage, callers, knock-out evidence, receipt

src/reconstruction/refinement/addMultipleReactions.m
src/reconstruction/refinement/addReaction.m                         # US3-US5 (CRLF)
test/verifiedTests/reconstruction/testModelManipulation/testBatchAddition.m
test/verifiedTests/reconstruction/testRefinement/testAddReaction.m  # new (US3-US5)
test/known-defects.md   # regenerated
```

No `contracts/`: the interface does not change. The behaviour is described by FR-001 to FR-006.

## Complexity Tracking

No violation.
