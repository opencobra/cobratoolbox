# Feature Specification: removeRxns removes the constraints its options name; removeMetabolites handles every removal

**Feature Branch**: `20261208-110251-remove-rxns-mets-fixes`

**Created**: 2026-12-08

**Status**: Draft

**Input**: Maintainer, 2026-12-08: "lets do removeRxns and removeMetabolites next". On whether the
help or the code of `ctrsRemoveMethod` is wrong, after asking what the words mean: "Fix the code
then check to see if any caller result down stream changes". The recommendation accepted with it:
the call sites that pass `'inclusive'` switch to `'exclusive'`, so that their results stay the same.

The branch is built on `20261206-225119-add-rxns-rules-input`, which is built on #2733 (duplicate
reaction IDs, which also changes `removeRxns`). This PR is to be merged after those two, and only if
they are approved.

## Background (verified 2026-12-08 on this branch, `verification/baselineCheck.m`)

`removeRxns(model, rxnRemoveList)` removes reactions. A model may also carry extra linear
constraints `C v (sense) d`, one row per constraint. `ctrsRemoveMethod` says which of these rows are
removed with the reactions. A row that is kept loses the removed reactions' coefficients, which is
the same as fixing their flux at 0.

The words describe how a constraint relates to the removed reactions, exactly as `metRemoveMethod`
does for metabolites in the same function and as `getCorrespondingRows` defines them:
- **exclusive** (default): remove a constraint that involves *only* removed reactions;
- **inclusive**: remove a constraint that involves *any* removed reaction.

Example model (`R1..R4`), remove R1. Constraints: `mixed12: v1 + v2 <= 5`, `mixed34: v3 + v4 <= 6`,
`only1: v1 <= 7`, `empty` (no coefficient).

1. **`'exclusive'` and `'inclusive'` are swapped** (wrong-result). The default removes `mixed12`,
   `only1`, `empty`: the cap on v2 is lost. `'inclusive'` removes `only1`, `empty` and keeps
   `mixed12` as `v2 <= 5`. The metabolite block passes the removed reactions (`~selectRxns`) to
   `getCorrespondingRows`; the constraint block passes the kept ones (`selectRxns`).
2. **`'infeasible'` keeps constraints the removal makes infeasible** (wrong-result). With
   `mixed12: v1 + v2 >= 15`, `only1: v1 >= 7` and `ub = 10`, removing R1 keeps all constraints, and
   FBA on the result is infeasible (stat 0). The code tests only constraints with no kept reaction,
   and tests them with the removed reactions' coefficients instead of the kept ones.
3. **`'legacy'` stops on a model with `C` but no `ctrs`** (error): "Unrecognized field name "ctrs"".
4. **`'legacy'` reports nothing removed** (wrong-result): it removes `only1` and `empty`, but the
   third output is `{''}`.
5. **`metRemovedList` is `{''}` when `metFlag` is false** (cosmetic): a list with one empty name,
   although no metabolite was removed. `ctrsRemovedList` is `{''}` in the same way when no constraint
   is removed, or the model has no `C`.
6. **(found 2026-12-08) A model with extra variables gets an inconsistent `D`** (wrong-result).
   When constraints are removed, `C`, `d`, `dsense`, `ctrs` and `ctrNames` lose their rows, but `D`
   (constraints x extra variables) keeps all of them. `verifyModel` then reports "Size of D does not
   match elements in ctrs".

`removeMetabolites(model, metRemoveList)` removes metabolites, and by default every reaction that
involves one of them.

7. **Removing every metabolite returns the input model unchanged** (wrong-result). The same happens
   for any removal from a model with no reactions. With two outputs the call stops: "Output argument
   "rxnRemovedList" ... not assigned". An early `return` on an empty `S` returns before the reduced
   model is assigned.
8. **`rxnRemovedList` is a number (`[]`) when `removeRxnFlag` is false** (cosmetic). The help
   documents a cell array of reaction names.

### Who uses the options (call sites in this repository)

| Option passed | Call sites |
|---|---|
| `'inclusive'` | 7 in `src` (`findFluxConsistentSubset`, `findSignedCyclicFluxConsistentSubset`, `findStoichConsistentSubset`, `findThermoConsistentFluxSubset` twice, `thermoKernel`, `createTissueSpecificModel`); 2 in `test/tutorialDerived`; 2 in the `tutorials` submodule |
| `'infeasible'` | 4 in `src` (`fastcore`, `XomicsToModel` twice, `regulariseMitochondrialReactions`); 1 in `test/tutorialDerived`; the `tutorials` and `papers` submodules |
| `'legacy'` | tests only |
| default | every other call (about 110 in `src`), including `removeMetabolites` itself |

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The constraint options do what their names say (Priority: P1)

A modeller removes reactions from a model with extra constraints, and the constraints that are
removed are the ones the option names. The default removes only constraints left without any reaction,
so removing a reaction behaves like fixing its flux at 0.

**Why this priority**: today the default silently drops constraints that still limit the reactions
that remain, which changes the results of every analysis on the reduced model.

**Independent Test**: remove R1 from the example model with each option and compare the removed
constraints, the kept rows and the third output.

**Acceptance Scenarios**:

1. **Given** the example model, **When** R1 is removed with the default, **Then** `only1` and
   `empty` are removed, `mixed12` is kept as `v2 <= 5`, and the third output is `{'only1';'empty'}`.
2. **Given** the same model, **When** R1 is removed with `'inclusive'`, **Then** `mixed12`, `only1`
   and `empty` are removed and only `mixed34` is kept.
3. **Given** a caller that passed `'inclusive'` before this change, **When** it now passes
   `'exclusive'`, **Then** it removes the same constraints as before.
4. **Given** the same model, **When** R1 is removed with `'legacy'`, **Then** the result is that of
   the default, and the third output lists the removed constraints.

---

### User Story 2 - 'infeasible' keeps the reduced model feasible (Priority: P1)

A modeller who removes reactions with `'infeasible'` gets a model in which every constraint that
involved a removed reaction and cannot be met without it has been removed.

**Why this priority**: `fastcore` and `XomicsToModel` use this option to build context-specific
models; a constraint that cannot be met makes the whole model infeasible.

**Independent Test**: the infeasible example; FBA on the result.

**Acceptance Scenarios**:

1. **Given** the infeasible example, **When** R1 is removed with `'infeasible'`, **Then** `mixed12`
   (`v2 >= 15`, but `v2 <= 10`) and `only1` (`0 >= 7`) are removed, `mixed34` is kept, and FBA on the
   result is feasible.
2. **Given** a constraint involving a removed reaction that can still be met by the kept reactions,
   **When** the reaction is removed with `'infeasible'`, **Then** that constraint is kept without the
   removed reaction's coefficient.

---

### User Story 3 - The removed lists are lists, and the model stays consistent (Priority: P2)

The second and third outputs of `removeRxns`, and the second output of `removeMetabolites`, are
always lists of what was removed: empty when nothing was removed. A model with extra variables keeps
a `D` whose rows match the constraints, and a model with `C` but no `ctrs` works with every option.

**Acceptance Scenarios**:

1. **Given** `metFlag` false, **Then** `metRemovedList` is an empty cell array.
2. **Given** no constraint removed, or a model without `C`, **Then** `ctrsRemovedList` is an empty
   cell array (or, without `ctrs`, an all-false logical vector with one entry per constraint, as
   documented; for a model without `C`, an empty cell array).
3. **Given** a model with `C` but no `ctrs`, **When** any option is used, **Then** the call succeeds
   and `ctrsRemovedList` marks the removed rows.
4. **Given** a model with extra variables, **When** constraints are removed, **Then** `D` loses the
   same rows as `C`, and `verifyModel` reports no inconsistency.
5. **Given** `removeRxnFlag` false, **Then** `removeMetabolites`' `rxnRemovedList` is an empty cell
   array.

---

### User Story 4 - removeMetabolites removes what it is asked to, whatever the model (Priority: P2)

**Acceptance Scenarios**:

1. **Given** the four-metabolite model, **When** every metabolite is removed, **Then** the result has
   no metabolites and no reactions (every reaction involved a removed metabolite), and
   `rxnRemovedList` lists the four reactions.
2. **Given** a model with metabolites but no reactions, **When** one metabolite is removed, **Then**
   it is gone, and `rxnRemovedList` is empty.

---

### User Story 5 - The maintainer knows which callers' results change (Priority: P1)

Before the change is committed, the maintainer gets a list of every call, made while the verified
test suite runs, whose result differs between the old and the fixed functions, with the calling
function and line, and an explanation of each difference.

**Why this priority**: the maintainer asked for it ("check to see if any caller result down stream
changes"); the default of a function with about 110 callers changes.

**Independent Test**: the report exists, covers the whole verified suite, and every differing call
in it is explained.

**Acceptance Scenarios**:

1. **Given** the whole verified test suite, **When** it runs with both versions compared on each
   call, **Then** every call from outside the two functions is recorded as same or different, with
   its call site.
2. **Given** a recorded difference, **Then** the report says which outputs differ and why (which
   fix), and whether the caller's own test still passes.
3. **Given** the suite run with the fixed functions, **Then** its pass/fail results are compared with
   a run on the base branch, and every new failure is explained.

### Edge Cases

- A constraint that involves no reaction at all before the removal (an empty row) is removed by
  every method, as it was before by `'exclusive'`, `'inclusive'` and `'legacy'`. With
  `'infeasible'` it was kept before.
- A constraint row that has an extra-variable coefficient (`D`) is not "without any reaction" for
  this purpose: it still constrains the extra variable and is treated like a row with a kept entry.
- Removing a reaction can leave a kept constraint that cannot be met (`v1 + v2 >= 7` with `v2 <= 5`).
  With `'exclusive'` it stays, and the reduced model is infeasible: that is the result of removing a
  reaction the model needs. `'infeasible'` is the option that removes it.
- `'infeasible'` tests each constraint on its own, against the kept reactions' bounds, not together
  with the other constraints or `S v = b`. The help says so.
- `removeMetabolites` calls `removeRxns` with the default, so on a model with `C` the constraints it
  removes change as in User Story 1.
- An unknown `ctrsRemoveMethod` stops with an error naming the accepted values (before, the switch
  fell through and the next line failed with an undefined variable).
- Duplicate reaction IDs (#2733) keep their behaviour: every copy is removed, with a warning.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: With `ctrsRemoveMethod` `'exclusive'` (default), `removeRxns` MUST remove exactly the
  constraints that have no coefficient on a kept reaction and no extra-variable coefficient.
- **FR-002**: With `'inclusive'`, `removeRxns` MUST remove the constraints of FR-001 and every
  constraint with a coefficient on a removed reaction.
- **FR-003**: With `'infeasible'`, `removeRxns` MUST remove the constraints of FR-001 and every
  constraint with a coefficient on a removed reaction that cannot be met by the kept reactions within
  their bounds; other constraints are kept.
- **FR-004**: `'legacy'` MUST give the same model as `'exclusive'` and report what it removed; it
  MUST work on a model without `ctrs`.
- **FR-005**: Every kept constraint MUST lose only the removed reactions' coefficients; its other
  coefficients, right-hand side, sense, ID and name are unchanged.
- **FR-006**: When constraints are removed, `D` MUST lose the same rows as `C`.
- **FR-007**: `ctrsRemovedList` MUST be the removed `ctrs` as a column cell array (empty when none),
  or, for a model without `ctrs`, a logical vector marking the removed rows; for a model without `C`,
  an empty cell array.
- **FR-008**: `metRemovedList` MUST be an empty cell array when `metFlag` is false.
- **FR-009**: An unknown `ctrsRemoveMethod` MUST stop with an error that names the accepted values.
- **FR-010**: The 7 call sites in `src` and the 2 in `test/tutorialDerived` that pass
  `'ctrsRemoveMethod','inclusive'` MUST pass `'exclusive'`, so that they remove the same constraints
  as before.
- **FR-011**: `removeMetabolites` MUST return the reduced model and `rxnRemovedList` for every
  removal, including the removal of every metabolite and removals from a model without reactions.
- **FR-012**: `removeMetabolites`' `rxnRemovedList` MUST be an empty cell array when `removeRxnFlag`
  is false.
- **FR-013**: The help of both functions MUST state the exact behaviour of every option and output,
  and carry a dated NOTE with the behaviour before and after.
- **FR-014**: `testRemoveRxns` and a `testRemoveMetabolites` MUST cover every line of their function,
  or document each uncovered line as an exemption (III-Coverage); the defect entries fixed here are
  removed from the test headers and the registry is regenerated.
- **FR-015**: The comparison of User Story 5 MUST be run and reported to the maintainer before the
  commit.

### Key Entities

- **Constraint row**: one row of `C` (and `D`), with `d`, `dsense`, `ctrs`, `ctrNames`.
- **Kept / removed reactions**: the partition of `model.rxns` made by `rxnRemoveList`.
- **Call record**: one call to `removeRxns`/`removeMetabolites` from outside these functions during
  the suite: call site, test, whether the old and fixed outputs are equal, and which outputs differ.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: For the example model, each option removes exactly the constraints listed in User
  Stories 1 and 2, and FBA on the `'infeasible'` result is feasible.
- **SC-002**: The 9 call sites switched to `'exclusive'` give the same outputs as before on every
  call made by the verified suite.
- **SC-003**: Every call made by the verified suite is classified as same or different, and every
  difference is explained in the report.
- **SC-004**: No verified test that passes on the base branch fails on this branch, unless the
  report explains why its old expectation was the defect.
- **SC-005**: Both tests cover 100% of their function's lines, or document each exemption.
- **SC-006**: The registry no longer lists the eight defects above.

## Assumptions

- The two submodules (`tutorials`, `papers`) are separate repositories and are not changed here.
  Their calls with `'inclusive'` will change behaviour; the report and the PR say so.
- The verified test suite is the available record of how callers use these functions; callers not
  reached by any test are reviewed by reading their code where the comparison shows they matter.
- The solver used for `'infeasible'` and FBA checks is the one available on this machine (glpk);
  tests that need an unavailable solver or toolbox are skipped, as in earlier runs.

## Traceability

| Acceptance criterion | Discharging test | src/<domain>/ function under test |
|----------------------|------------------|-----------------------------------|
| US1 / FR-001, FR-002, FR-004, FR-005, FR-009 | testRemoveRxns under test/verifiedTests/reconstruction/testRefinement/ | src/reconstruction/refinement/removeRxns.m |
| US2 / FR-003 | testRemoveRxns | src/reconstruction/refinement/removeRxns.m |
| US3 / FR-006, FR-007, FR-008 | testRemoveRxns | src/reconstruction/refinement/removeRxns.m |
| US3, US4 / FR-011, FR-012 | testRemoveMetabolites under test/verifiedTests/reconstruction/testRefinement/ | src/reconstruction/refinement/removeMetabolites.m |
| US1 / FR-010 | the comparison report (verification/) and the callers' own tests | the 7 src callers |
| US5 / FR-015 | the comparison report (verification/) — (no source function) | — |
| FR-013, FR-014 | help review, coverage records, registry regeneration | both functions |
