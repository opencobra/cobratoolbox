# Feature Specification: addMultipleReactions keeps grRules and rxnGeneMat consistent with a rules input

**Feature Branch**: `20261206-225119-add-rxns-rules-input`

**Created**: 2026-12-06

**Status**: Draft

**Input**: Maintainer, 2026-12-06: "lets start with this one: Two defects of addMultipleReactions remain." On how the work is split: "we have to make each PR on top of the previous one and put a comment to show that this should be merged after the previous one and on the condition that the previous fix is approved. So with this rationale lets go with build on top of the previous fix. for 2: go with your recommendation. also do the optional fix".

The branch is built on `20261130-122828-duplicate-rxn-ids` (the duplicate-reaction-IDs PR), which also changes `addMultipleReactions`. This PR is to be merged after that one, and only if it is approved.

## Background (verified 2026-12-06 on the base branch)

A model holds the gene rule of each reaction three times:
- `rules`: by gene index, e.g. `x(1)`;
- `grRules`: by gene name, e.g. `g1`;
- `rxnGeneMat`: the reactions x genes 0/1 incidence matrix.

Three defects are recorded in the back-fill campaign's quarantine test for `addMultipleReactions` and in `testBatchAddition`:

1. **A `rules` input leaves the new reactions' `grRules` and `rxnGeneMat` empty** (wrong-result). `addMultipleReactions(m, {'N1','N2'}, {'a[c]','b[c]'}, [1 0; -1 1], 'rules', {'x(1)', ''})` gives N1 the rule `x(1)`, but an empty grRule and an all-zero rxnGeneMat row. With a `genes` list, the rule is translated correctly (`x(2) | x(1)`), but grRules and rxnGeneMat again stay empty.
   - **Cause**: the update block looks for the new rules in the input model (`model.rules`), whose rules were never extended. It builds the grRules from `newmodel.grRules`, which were just reset to `''`, and names the genes from `model.genes`, which misses the genes just added.
   - **Consequence (checked)**: on a model where gene g1 catalyses R1, adding N1 with the rule `x(1)` and then `deleteModelGenes(m2, 'g1')` constrains only R1. FBA gives 1000 before and after the knock-out, where it should be 0: `deleteModelGenes` selects the reactions to test from `rxnGeneMat`.
2. **A `rules` input on a model without a `rules` field stops** (error) with "Unrecognized field name "rules"". The code creates `newmodel.rules` (generateRules) and then reads `model.rules`.
3. **An option given as a matrix stops with "Formatted arguments must be scalar."** (cosmetic) instead of the intended message. Line 171 passes `size(values)`, a vector, as one formatted argument.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Reactions added with a rules input carry consistent gene information (Priority: P1)

A modeller adds reactions with gene rules given as `rules` (with or without a `genes` list). The new reactions then have matching `rules`, `grRules` and `rxnGeneMat` entries, so gene knock-outs and gene-based queries see them.

**Why this priority**: as it stands, gene deletion silently misses these reactions, which gives wrong knock-out results.

**Independent Test**: add reactions with a rules input, with and without a genes list, and on a model without a rules field. Check that the three fields agree and that a gene knock-out constrains the new reaction.

**Acceptance Scenarios**:

1. **Given** a model with genes, grRules and rxnGeneMat, **When** reactions are added with `'rules'`, **Then** each new reaction's grRule is its rule written with gene names, its rxnGeneMat row marks exactly the genes in its rule, and the existing reactions' entries are unchanged.
2. **Given** a `'genes'` list with genes new to the model, **When** reactions are added with `'rules'` that refer to that list, **Then** the new genes are added, and the grRules and rxnGeneMat of the new reactions name and mark the right genes.
3. **Given** a model without a `rules` field, **When** reactions are added with `'rules'`, **Then** the call succeeds and the three fields agree.
4. **Given** the knock-out example above, **When** g1 is deleted, **Then** both R1 and N1 are constrained and FBA gives 0.

---

### User Story 2 - A wrongly sized option gives its own message (Priority: P2)

A user passes a per-reaction option as a matrix and gets the intended message, which names the field and its dimensions.

**Why this priority**: cosmetic, but it makes the function free of recorded defects for the back-fill.

**Independent Test**: `addMultipleReactions(model, {'ExA','CS','BToC'}, {'A','b','c'}, eye(3), 'lb', ones(2,3))` stops with "The supplied field lb has dimension 3x2. But should be a 3x1 vector".

**Acceptance Scenarios**:

1. **Given** a matrix-shaped option, **When** the reactions are added, **Then** the error names the field and its dimensions.

### Edge Cases

- **A model without `grRules` or `rxnGeneMat`**: these fields are not created; only the fields the model has are updated, as before (maintainer, 2026-12-06: "go with your recommendation"). `deleteModelGenes` builds `rxnGeneMat` itself when it is missing.
- **Both `'rules'` and `'grRules'` given**: `rules` take precedence, as before, and the grRules are rebuilt from them.
- **New reactions with an empty rule**: an empty grRule and an all-zero rxnGeneMat row.
- **Reactions skipped as duplicates** (by the base branch's change): their rules are dropped before the update, as now.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: With a `'rules'` input, the `grRules` of every new reaction MUST be its rule written with the gene names of the resulting model, with `&` written as `and` and `|` as `or`, as `creategrRulesField` writes them.
- **FR-002**: With a `'rules'` input, if the model has `rxnGeneMat`, every new reaction's row MUST mark exactly the genes its rule refers to. The matrix MUST have a column for every gene, including genes added by the call.
- **FR-003**: A `'rules'` input MUST work on a model without a `rules` field.
- **FR-004**: The entries of the reactions already in the model MUST NOT change.
- **FR-005**: A matrix-shaped per-reaction option MUST stop with the message that names the field and its dimensions.
- **FR-006**: The interface and all other behaviour of `addMultipleReactions` MUST be unchanged, including the base branch's handling of duplicate IDs. The help gets a dated NOTE.
- **FR-007**: Each fix MUST have a test that fails on the base branch's code and passes after the fix. The fixed defect entries are removed from the test header, and the defect registry is regenerated.
- **FR-008**: Every changed line MUST be covered, or exempted with its reason.

### Key Entities

- **Gene rule fields of a reaction**: `rules` (by index), `grRules` (by name) and the `rxnGeneMat` row. They are three views of one Boolean gene-protein-reaction rule and must agree.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In every scenario of US1, the three gene-rule fields of every new reaction agree: the grRule equals the rule written with gene names, and the rxnGeneMat row marks exactly the rule's genes.
- **SC-002**: In the knock-out example, deleting g1 constrains R1 and N1 (checked by the test without a solver), and the FBA optimum is 0, where it is 1000 with the base branch's code (recorded as evidence in `verification/knockout.txt`).
- **SC-003**: The tests of `addMultipleReactions` and of its callers pass. The tests that exercise the three fixes fail on the base branch's code.
- **SC-004**: Every changed line is covered.

## Assumptions

- The base branch (duplicate reaction IDs) is merged first. If it is rejected, this change must be rebased onto `develop`; the fix itself does not depend on the duplicate handling.
- No function in `src` calls `addMultipleReactions` with `'rules'` (checked 2026-12-06: only the help examples of `addMultipleReactionsIT`). The fix affects user scripts that do.
- The back-fill campaign's quarantine test `testAddMultipleReactions.m` (on the unmerged branch `20261125-161147-blocker-fixes-two`) records these defects. When both branches are merged, its entries are fixed and must be removed (III-Defects re-check). This is recorded in review.md for the maintainer.

## Traceability

| Acceptance criterion | Discharging test | src/<domain>/ function under test |
|----------------------|------------------|-----------------------------------|
| US1-1, US1-2, FR-001, FR-002, FR-004, SC-001 | test/verifiedTests/reconstruction/testModelManipulation/testBatchAddition | src/reconstruction/refinement/addMultipleReactions |
| US1-3, FR-003 | testBatchAddition | src/reconstruction/refinement/addMultipleReactions |
| US1-4, SC-002 | testBatchAddition (knock-out section: constrained reactions and bounds); FBA in verification/knockoutExample.m | src/reconstruction/refinement/addMultipleReactions |
| US2-1, FR-005 | testBatchAddition | src/reconstruction/refinement/addMultipleReactions |
| FR-006, FR-007, FR-008, SC-003, SC-004 | the callers' tests and the coverage run | — |
