# Feature Specification: addMultipleReactions keeps grRules and rxnGeneMat consistent with a rules input; addReaction keeps subsystems and uses its documented coefficients

**Feature Branch**: `20261206-225119-add-rxns-rules-input`

**Created**: 2026-12-06

**Status**: Draft

**Input**: Maintainer, 2026-12-06: "lets start with this one: Two defects of addMultipleReactions remain." On how the work is split: "we have to make each PR on top of the previous one and put a comment to show that this should be merged after the previous one and on the condition that the previous fix is approved. So with this rationale lets go with build on top of the previous fix. for 2: go with your recommendation. also do the optional fix".

Maintainer, 2026-12-06, after the addMultipleReactions part was committed: "lets also do another fix on this same branch". Chosen in a question: "addReaction (Recommended)". This adds US3 to US5 (the addReaction part, below).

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

### addReaction (verified 2026-12-06 on this branch)

These defects are recorded in #2730's quarantine test for `addReaction`. On the model `createModel({'R1','R2','R3'}, ..., {'a[c] -> b[c]', 'b[c] -> ', 'c[c] -> '}, 'grRuleList', {'g1','',''})`:

4. **A `metaboliteList` without `stoichCoeffList`** (error): `addReaction(m, 'N1', 'metaboliteList', {'a[c]','b[c]'})` stops with "Index exceeds array bounds." (line 341). The help says that without `stoichCoeffList` "all stoichiometries are assumed to be -1". For an existing reaction the same call does not stop, but it is wrong: `addReaction(m, 'R1', 'metaboliteList', {'a[c]','c[c]'})` reuses R1's old coefficients by position and gives the column `[-1 0 1]` instead of `[-1 0 -1]`.
5. **Changing an existing reaction erases its subsystem** (wrong-result). With `m.subSystems{1} = {'Glyc'}`, `addReaction(m, 'R1', 'lowerBound', -5)` keeps the new bound and the gene rule, but sets `subSystems{1}` to `{''}`. The same happens with a new `reactionFormula`, and on a model whose subsystems are stored as text (`{'Glyc'; ...}`), where the entry also changes type. The function reads the default subsystem of an existing reaction from the legacy field `subSystem`, so with `subSystems` the default `{''}` is written over the reaction's subsystem.
6. **`rxnIDexists` holds the position of the identical reaction, not its ID** (cosmetic). The help says "ID". Four callers use the output as a position (`getOrgansFromHarvey`, `testATPYieldFromCsources`, `testPathway`, `addSinkReactions`), so the help is corrected, not the output (Principle II).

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

---

### User Story 3 - A metabolite list without coefficients uses the documented -1 (Priority: P1)

A user adds a new reaction from a metabolite list without coefficients, as the help allows, and gets coefficients of -1 for every metabolite. Changing an existing reaction this way stops and asks for the coefficients.

**Why this priority**: the documented call form stops with an error. For an existing reaction it silently gives wrong coefficients; there it now stops and asks for the coefficients.

**Independent Test**: new and existing reactions with a metabolite list and no coefficients.

**Acceptance Scenarios**:

1. **Given** the model above, **When** `addReaction(m, 'N1', 'metaboliteList', {'a[c]','b[c]'})`, **Then** N1's column has -1 for a and b.
2. **Given** an existing reaction, **When** it is changed with a metabolite list and no coefficients, **Then** the call stops with an error that asks for `stoichCoeffList`, and the model is not changed (maintainer, 2026-12-06: "I prefer the error option for already existing reactions"). Today it silently reuses the old coefficients by position: R1 (a -> b) with the list `{b, a}` becomes b -> a.
3. **Given** a metabolite list with coefficients, or a formula, **Then** the result is as before.

---

### User Story 4 - Changing an existing reaction keeps its subsystem (Priority: P1)

A user changes a bound, the formula or another property of an existing reaction, and the reaction keeps its subsystem, as it keeps its other properties.

**Why this priority**: the subsystem is silently erased (wrong result for subsystem-based analyses).

**Independent Test**: change an existing reaction's bound and formula on models with cell and with text subsystems. Its subsystem entry is identical before and after; an explicit `subSystem` still replaces it.

**Acceptance Scenarios**:

1. **Given** `subSystems{1} = {'Glyc'}`, **When** R1's lower bound is changed, **Then** `subSystems{1}` is still `{'Glyc'}`, and the bound is changed.
2. **Given** a new formula for R2, **Then** R2's subsystem is kept.
3. **Given** a model with text subsystems, **Then** the entry is kept, as text.
4. **Given** an explicit `'subSystem', 'New'`, **Then** the subsystem is replaced, as before.
5. **Given** a new reaction without `subSystem`, **Then** its subsystem is `{''}`, as before.

---

### User Story 5 - The help describes rxnIDexists as it is (Priority: P3)

The help of the second output says that it holds the position of the identical reaction in `model.rxns`, which is what it returns and how callers use it.

**Independent Test**: `[r, ex] = addReaction(m, 'N1', 'reactionFormula', 'a[c] -> b[c]', 'checkDuplicate', true)` returns `ex = 1`, and `m.rxns{ex}` is `'R1'` (the behaviour is unchanged and asserted).

### Edge Cases

- **A model without `grRules` or `rxnGeneMat`**: these fields are not created; only the fields the model has are updated, as before (maintainer, 2026-12-06: "go with your recommendation"). `deleteModelGenes` builds `rxnGeneMat` itself when it is missing.
- **Both `'rules'` and `'grRules'` given**: `rules` take precedence, as before, and the grRules are rebuilt from them.
- **New reactions with an empty rule**: an empty grRule and an all-zero rxnGeneMat row.
- **Reactions skipped as duplicates** (by the base branch's change): their rules are dropped before the update, as now.
- **addReaction with an empty `stoichCoeffList` given explicitly** (`'stoichCoeffList', []`) and a metabolite list: also -1, as "if not provided" covers it.
- **addReaction on a model with only the legacy `subSystem` field**: unchanged behaviour (no `subSystems` field is created unless `subSystem` is given).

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

- **FR-009**: `addReaction` with a `metaboliteList` and no (or an empty) `stoichCoeffList`, and no `reactionFormula`, MUST use -1 for every listed metabolite for a **new** reaction, as the help states. For an **existing** reaction it MUST stop with an error (identifier `COBRA:addReaction:missingStoichCoeffs`) that asks for `stoichCoeffList`, instead of reusing the old coefficients by position (maintainer, 2026-12-06). The help says so.
- **FR-010**: When `addReaction` changes an existing reaction and `subSystem` is not given, the reaction's `subSystems` entry MUST stay exactly as it was (value and type).
- **FR-011**: The help of `rxnIDexists` MUST describe what it returns: the position in `model.rxns` of the identical reaction. The returned value MUST NOT change.
- **FR-012**: All other behaviour of `addReaction` MUST be unchanged. It gets a dated NOTE. Its tests go in a new `test/verifiedTests/reconstruction/testRefinement/testAddReaction.m` (the path #2730 uses for its quarantine-only file), with every changed line covered.

- **FR-013**: The two tests this feature changes, `testAddReaction` and `testBatchAddition`, MUST aim for 100% line coverage of the whole function each tests (constitution III-Coverage), not only the changed lines. Every reachable line is covered; any line left uncovered is listed with its reason under "Coverage exemptions" in the test header. Each header also declares its Tier, and calls `prepareTest()` after the `cd(fileDir)` boilerplate. A line that can only be reached through a defect is handled as III-Defects defines: it is recorded in the header, and the defect is reported to the maintainer (maintainer, 2026-12-06: "when we are improving a test it is always a good opportunity to increase its coverage").

- **FR-014**: Two more `addReaction` defects, found on 2026-12-06 while raising the coverage, are fixed (maintainer, 2026-12-06: "Fix both on this branch"):
  - **Swallowed append errors.** The step that appends the new reaction's column was wrapped in `try ... catch disp('test')`. On an inconsistent model (S with more rows than mets) it printed `test` and returned a corrupted model: rxns and bounds extended, S not. The error now propagates.
  - **Swallowed parse errors.** In the deprecated positional signature, a parse error was swallowed unless the first extra argument was text: `addReaction(m, 'N1', {'a[c]','b[c]'}, 'x')` ignored the invalid coefficient. With FR-009 it would silently give -1, -1. The parse error is now rethrown.

  Valid calls behave as before. Both are tested and described in the NOTE and the PR.

### Key Entities

- **Gene rule fields of a reaction**: `rules` (by index), `grRules` (by name) and the `rxnGeneMat` row. They are three views of one Boolean gene-protein-reaction rule and must agree.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In every scenario of US1, the three gene-rule fields of every new reaction agree: the grRule equals the rule written with gene names, and the rxnGeneMat row marks exactly the rule's genes.
- **SC-002**: In the knock-out example, deleting g1 constrains R1 and N1 (checked by the test without a solver), and the FBA optimum is 0, where it is 1000 with the base branch's code (recorded as evidence in `verification/knockout.txt`).
- **SC-003**: The tests of `addMultipleReactions` and of its callers pass. The tests that exercise the three fixes fail on the base branch's code.
- **SC-004**: Every changed line is covered.

- **SC-005**: The three addReaction triggers give the documented results: a column of -1 coefficients, an unchanged subsystem, and `rxnIDexists` equal to the position, as described in the help. The tests of addReaction's callers pass.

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
| US3, FR-009 | test/verifiedTests/reconstruction/testRefinement/testAddReaction | src/reconstruction/refinement/addReaction |
| US4, FR-010 | testAddReaction | src/reconstruction/refinement/addReaction |
| US5, FR-011 | testAddReaction (the value) and the help | src/reconstruction/refinement/addReaction |
| FR-012, SC-005 | testAddReaction, the callers' tests and the coverage run | src/reconstruction/refinement/addReaction |
| FR-006, FR-007, FR-008, SC-003, SC-004 | the callers' tests and the coverage run | — |
