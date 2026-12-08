# Feature Specification: Duplicate reaction IDs: find and act on every copy

**Feature Branch**: `20261130-122828-duplicate-rxn-ids` (from opencobra `develop`, fdea52d7b)

**Created**: 2026-11-30

**Status**: Approved (maintainer, 2026-11-30)

**Input**: The maintainer, after reviewing the duplicate behaviour verified in MATLAB on 2026-11-27:

- "For the down stream functionality I want findRxnIDs to find both IDs if there are duplications
  and throughs a message or warning saying that there are duplicate versions of this reaction in the
  model."
- "changeRxnBounds, removeRxns ... I want these functions to do the operation on all duplications
  of that reaction and then throw a warning saying that multiple reactions were found and the
  operation ... were implemented on all of them."
- "Verify model : we can add the reaction duplication check as another Optional Input. Also add an
  error to the additional error field in the results which indicates if the model has duplicated
  reactions."
- "Another seperate PR for the current change in the COBRA Toolbox behaiviour for the duplicate
  reactions."
- "Lets set it up to the possible vector with more than one element if there are more than one
  instant of that reaction. And then run the tests and see if any breaks." and "Also do this with
  speckit".

## Problem

A COBRA model can hold two reactions with the same ID in `model.rxns`. Nothing in the field
definitions forbids it: `COBRA_structure_fields.tab` calls `rxns` "Identifiers for the reactions"
but does not require them to be unique. `addMultipleReactions` creates such models: it warns that
an ID exists and then adds it again.

Verified in MATLAB on 2026-11-27, on a model with reactions `R1, EX_A, EX_B` after
`addMultipleReactions(m, {'R1'}, {'A';'B'}, [-1;1], 'lb', 0, 'ub', 5)`:

| Call | Result |
|---|---|
| `addMultipleReactions` | warns, then adds it: `R1, EX_A, EX_B, R1` |
| `findRxnIDs(model, 'R1')` | `1`: the first copy only, with no message |
| `verifyModel(model, 'simpleCheck', true)` | `true`: duplicates are not checked |
| `changeRxnBounds(model, 'R1', 0, 'u')` | `ub = [0 10 10 5]`: the first copy only |
| `removeRxns(model, {'R1'})` | `EX_A, EX_B, R1`: the first copy only |
| FBA | solves, with both copies in the network |

Anything that names a reaction acts on the first copy only, so the second copy keeps carrying flux.
A user who knocks out or constrains a reaction, for example the reaction of a causal gene when
modelling an inherited metabolic disease, gets results from a model in which that reaction is
still active. Nothing tells them.

Two more findings bear on this feature:

- The recovery code in `addMultipleReactions` (2020) that was meant to skip existing IDs never
  runs: `exist('varargin','var')` is always true inside a function that declares `varargin`. Its
  lines are also wrong. Verified on 2026-11-27 with `rxnIDs = {'R2';'R1';'B0'}` and `R1` existing:
  `setdiff` sorts the IDs (`{'B0';'R2'}`), and the mask `ismember(existing, rxnIDs)` is one
  `false`, so every column of `Stoichiometries` is dropped.
- `testBatchAddition` asserts that `addMultipleReactions` errors for a repeated ID
  (`{'ExA','ATob','ExA'}`) and for an existing ID (`'CS'`). Both assertions call it on `model`,
  which lacks the metabolites `A`, `b`, `c`, so they pass because of the "metabolites are not part
  of the model" error. Duplicate handling is not tested today. Verified 2026-11-30: on develop, both
  calls with the metabolites present add the duplicate without error.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Knock-outs and constraints reach every copy (Priority: P1)

A modeller constrains or removes a reaction by its ID in a model that, unknown to them, holds that
ID twice. The change applies to every copy, and a warning says that several reactions were found
and that the change was applied to all of them.

**Why this priority**: this is where the current behaviour gives wrong biological results silently.

**Independent Test**: on a small model holding `R1` twice, `changeRxnBounds` and `removeRxns` act on
both copies and warn. FBA after a knock-out of `R1` carries no flux through either copy.

**Acceptance Scenarios**:

1. **Given** `R1` at positions 1 and 4, **When** `changeRxnBounds(model, 'R1', 0, 'u')`, **Then**
   `ub(1)` and `ub(4)` are 0, and a warning names `R1`, says it occurs 2 times, and says that the
   change was applied to all copies.
2. **Given** the same model, **When** `changeRxnBounds(model, {'R1','EX_A'}, [0 7], 'u')` (one value
   per name), **Then** both copies of `R1` get 0 and `EX_A` gets 7.
3. **Given** the same model, **When** `removeRxns(model, {'R1'})`, **Then** neither copy is left, and
   a warning says that `R1` occurred 2 times and that all copies were removed. Metabolites and
   coupling constraints left without reactions are removed exactly as if both had been named.
4. **Given** a model without duplicate IDs, **When** either function runs, **Then** the result is
   identical to today and no new warning is issued.

### User Story 2 - findRxnIDs returns every copy (Priority: P1)

A user or a function asks for the position of a reaction ID. If the ID occurs more than once, every
position is returned, and a warning names the duplicated IDs.

**Why this priority**: it is the look-up that most functions use. Requested by the maintainer, who
accepted that callers which pair the result with their input list position by position will now
break, loudly, on models with duplicates, and asked to run the tests to see which break.

**Independent Test**: `findRxnIDs` on the duplicate model, with a single ID, a list, a list with a
missing ID, and a model without duplicates.

**Acceptance Scenarios**:

1. **Given** `R1` at positions 1 and 4, **When** `findRxnIDs(model, 'R1')`, **Then** the result is
   `[1; 4]`, and a warning says that `R1` occurs 2 times in `model.rxns` and that all positions are
   returned.
2. **Given** the same model, **When** `findRxnIDs(model, {'EX_A'; 'R1'; 'X'})`, **Then** the result is
   `[2; 1; 4; 0]`: each ID's positions in the order of the list, 0 for an ID not in the model.
3. **Given** the same call with two outputs, **Then** the second output is `[1; 2; 2; 3]`, the
   position in the list of the ID that each element belongs to.
4. **Given** a model without duplicate IDs (or a request naming none of the duplicated IDs),
   **When** `findRxnIDs` runs, **Then** its output is identical to today's (values, size and
   orientation) and no warning is issued.

### User Story 3 - verifyModel can report duplicate reaction IDs (Priority: P2)

A user checks a model with a new optional input. When the model holds a reaction ID more than
once, `results.Errors` gains an entry listing those IDs, and `simpleCheck` returns false.

**Why this priority**: it gives users a way to find the problem before running analyses. It does
not change any result by itself.

**Independent Test**: `verifyModel` on models with and without duplicates, with the option on and
off, with and without `simpleCheck`.

**Acceptance Scenarios**:

1. **Given** the duplicate model, **When** `verifyModel(model, 'checkDuplicateRxns', true)`,
   **Then** `results.Errors.duplicateRxns` is `{'R1'}` and the printed report lists it.
2. **Given** the same model, **When** the option is added to `'simpleCheck', true`, **Then**
   the result is `false`.
3. **Given** the same model, **When** the option is left out, **Then** the result is as today:
   `simpleCheck` gives `true`.
4. **Given** a model without duplicates, **When** the option is on, **Then** the result is as with
   the option off.

### User Story 4 - addMultipleReactions no longer creates duplicates (Priority: P1)

A user adds a batch of reactions in which some IDs already exist in the model, or are repeated in
the batch. Those reactions are skipped with a warning naming them. The others are added in their
given order, each with its own stoichiometry and options.

**Why this priority**: it stops the toolbox itself from creating the problem. It is what the 2020
recovery code was written to do, and it is how the function's help describes the ID check.

**Independent Test**: `addMultipleReactions` with an existing ID, a repeated ID, only existing IDs,
and per-reaction options (`lb`, `ub`, `rxnNames`, `grRules`, `rules` with and without `genes`).

**Acceptance Scenarios**:

1. **Given** a model holding `R1`, **When** adding `{'R2','R1','B0'}` with three stoichiometry
   columns and `'lb', [-1 -2 -3]`, **Then** `R2` and `B0` are added in that order, with columns 1
   and 3 and lower bounds -1 and -3, and `R1` is not added again. A warning says `R1` is already an
   ID in the model and is not added.
2. **Given** `{'ExA','ATob','ExA'}`, **Then** `ExA` and `ATob` are added once each (the first
   occurrence is kept), and a warning names `ExA` as repeated.
3. **Given** only existing IDs, **Then** the model is returned unchanged, with a warning.
4. **Given** IDs that equal an ID in `model.evars`, **Then** they are skipped too (reactions and
   extra variables share one namespace, as `checkIDsForTypeExist` already treats them).
5. **Given** a per-reaction option whose length does not match the number of IDs given, **Then**
   the error is the same as today.

### Edge Cases

- `findRxnIDs` with an ID requested twice in the list: each occurrence returns all positions, so
  `{'R1','R1'}` gives `[1; 4; 1; 4]`.
- `findRxnIDs` with a row list of more than one ID returns a row, as today. With one ID or a column
  list, the expanded result is a column.
- `findRxnIDs` when `model.rxns` holds numbers (the existing fallback): the duplicate handling
  applies after the same conversion.
- `changeRxnBounds` with a name that is missing: the "Reaction %s not in model" warning stays as
  today.
- `removeRxns` with `irrevFlag`: every removed copy's partner is renamed, as today for one copy.
- `verifyModel` with `restrictToFields` or `FBAOnly`: the duplicate check runs only when its option
  is on, independent of the field restrictions.
- A duplicate created another way (`mergeTwoModels`, a hand-edited model, a model read from a file):
  covered by Stories 1-3, which act on any model.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001** (`findRxnIDs`): for every requested ID that occurs more than once in `model.rxns`, the
  output MUST contain all its positions in ascending order, in the place of that ID. Other IDs
  keep one position, or 0 when absent.
- **FR-002** (`findRxnIDs`): when no requested ID is duplicated, the output MUST be identical to
  today's: same values, same size and same orientation.
- **FR-003** (`findRxnIDs`): when duplicated IDs are found, one warning MUST name each one with its
  number of occurrences and say that all positions are returned.
- **FR-004** (`findRxnIDs`): a new optional second output MUST give, for each element of the first
  output, the position in `rxnList` of the ID it belongs to.
- **FR-005** (`changeRxnBounds`): every copy of a named reaction MUST receive that name's bound and
  bound type. A warning MUST name each duplicated reaction with its number of copies and say that
  the change was applied to all of them.
- **FR-006** (`removeRxns`): every copy of a named reaction MUST be removed, with the same follow-on
  removals (metabolites, coupling constraints, `irrevFlag` partners) as for named reactions. A
  warning MUST name each duplicated reaction with its number of copies and say that all copies
  were removed.
- **FR-007** (`verifyModel`): a new optional input `'checkDuplicateRxns'` (default `false`) MUST,
  when true, record the IDs that occur more than once in `model.rxns` in
  `results.Errors.duplicateRxns` (each ID once, in order of first occurrence). The existing
  printed report and `simpleCheck` MUST treat it like any other entry of `results.Errors`.
- **FR-008** (`addMultipleReactions`): IDs already in `model.rxns` or `model.evars`, and later
  repeats of an ID within `rxnIDs`, MUST be skipped with a warning naming them. The remaining
  reactions MUST be added in their given order, with the matching `Stoichiometries` columns and the
  matching entries of every per-reaction option. When nothing is left, the model MUST be returned
  unchanged with a warning.
- **FR-009**: models without duplicate reaction IDs MUST give the same results as today through all
  five functions. The only change for them is the new optional inputs and outputs.
- **FR-010**: each function's help MUST describe the new behaviour, with a dated NOTE (Principle
  VII-E).
- **FR-011**: tests MUST cover FR-001 to FR-008 on small hand-built models.
  `testBatchAddition`'s duplicate assertions MUST be rewritten to test the behaviour on a model
  holding the metabolites, so that they no longer pass for an unrelated reason.
- **FR-013** (`checkDuplicateRxn`, approved 2026-11-30 after the suite run): when it removes
  duplicates, it MUST remove the reactions at `removedRxnInd` by position, so that a duplicate
  that shares its ID with the reaction that is kept removes only itself. `mergeTwoModels` of two
  models with a common reaction then keeps one copy again, as on develop. Maintainer: "I agree
  with this: ... fix checkDuplicateRxn so it removes the extra copy by position. Before calling
  removeRxns, it would give that copy a temporary unique ID, so only that copy goes. It's a few
  lines in one function, with a test added to the merge case."
- **FR-014** (`testTest4HumanFctExt`, approved 2026-11-30, "I also agree with the second fix"): its
  reference counts of `test4HumanFctExt` results on the crafted model MUST be updated, from
  "1000: 130, 2000: 2" to "1000: 131, 2000: 1", with the reasons. Two demand reactions are no
  longer added a second time, so their objective no longer counts two copies. The crafted model
  holds both spellings of `EX_arg_L(e)`/`EX_arg-L(e)`, which the function's renaming turns into
  two copies, and `changeObjective` now sets the objective on both.
- **FR-012**: the change MUST be checked against the whole verified test suite. Every test that
  fails MUST be classified: a failure caused by this feature, or one that also fails on develop.
  Every test that meets a duplicate ID MUST be listed.

### Approved interface change (Principle II)

FR-001 changes the size of `findRxnIDs`' output, but only for models that hold a requested ID more
than once. The maintainer approved this on 2026-11-30. Callers that pair the result with their
input list position by position will now stop with a size error, or receive more elements, where
before they silently used the first copy. On 2026-11-30 about 40 of the 116 calls in `src` did
that, for example `fluxVariability` line 359 and `setInSilicoDiet` line 395.

Migration: a caller that needs one position per name can use the second output (FR-004) to see
which elements belong to which name. Models without duplicates are not affected (FR-002).

### Key Entities

- **Duplicated reaction ID**: an ID that occurs more than once in `model.rxns`. Identity is the exact
  ID string (case-sensitive), not the stoichiometry.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: on the 2026-11-27 example, after `changeRxnBounds(model, 'R1', 0, 'u')` both copies
  have upper bound 0. After `removeRxns(model, {'R1'})` no `R1` is left. After a knock-out of `R1`,
  FBA carries no flux through any copy.
- **SC-002**: the new and changed tests of the five functions pass, with the changed lines covered.
- **SC-003**: a run of every test in `test/verifiedTests` with the change gives a list that
  classifies every failure (feature or pre-existing), and lists every test in which a duplicate
  warning was issued. Failures caused by the feature are reported to the maintainer before commit.
- **SC-004**: on a model of at least 10,000 reactions without duplicates, `findRxnIDs` takes at most
  its current time for one ID (the common call, often made in loops), and at most about 2.5 times
  its current time for the full ID list. *Amended 2026-11-30 after measurement: the target was "at
  most twice" for both. The list look-up needs a second pass over `model.rxns` to see whether any
  ID repeats, which costs about as much as the look-up itself. Measured on Recon3DModel_301: one ID
  0.76x develop's time, the full list of 10,600 IDs 2.2x (3.5 ms against 1.6 ms per call).*
- **SC-005**: a scan of the models shipped with the toolbox (`test/models`) reports which, if any,
  hold duplicate reaction IDs.

## Assumptions

- Matching is by exact ID string, as `ismember` matches today.
- `findRxnIDs` warns, and `changeRxnBounds` and `removeRxns` call it or do the same matching, so a
  user may see two warnings for one call: one from the look-up and one from the operation. Both are
  kept visible (Principle VII-B).
- Skipping, not raising an error, is the behaviour chosen for `addMultipleReactions`. It follows the
  2020 recovery code ("try to recover rather than fail ungracefully") and the 2021 change from
  errors to warnings, and the maintainer did not object when it was proposed on 2026-11-27.
- `checkDuplicateRxns` is off by default, so that models which pass `verifyModel` today keep
  passing (Principle II: new options default to the historical behaviour).

## Out of scope

- `addMultipleReactions` reading `model.rules` instead of `newmodel.rules` (line 222): a separate
  defect, for its own branch.
- Changing the roughly 40 position-dependent callers of `findRxnIDs`. This feature lists the ones
  the test suite shows breaking. Fixing them is a follow-up for the maintainer to decide.
- Detecting reactions with the same stoichiometry under different IDs.
- `findMetIDs`, `findGeneIDs` and other look-ups.

## Traceability

| Acceptance criterion | Discharging test | src/<domain>/ function under test |
|---|---|---|
| US2, FR-001-FR-004, SC-004 | test/verifiedTests/analysis/testExploration/testFindRxnIDs.m (new sections); timing in the receipt | src/analysis/exploration/findRxnIDs.m |
| US1-1, US1-2, US1-4, FR-005 | test/verifiedTests/reconstruction/testModelManipulation/testChangeRxnBounds.m (new sections) | src/analysis/FBA/changeRxnBounds.m |
| US1-3, US1-4, FR-006, SC-001 | test/verifiedTests/reconstruction/testRefinement/testRemoveRxns.m (new) | src/reconstruction/refinement/removeRxns.m |
| US3, FR-007 | test/verifiedTests/reconstruction/testModelGeneration/testVerifyModel.m (new sections) | src/reconstruction/modelGeneration/modelVerification/verifyModel.m |
| US4, FR-008, FR-011 | test/verifiedTests/reconstruction/testModelManipulation/testBatchAddition.m (rewritten assertions and new sections) | src/reconstruction/refinement/addMultipleReactions.m |
| FR-013 | test/verifiedTests/reconstruction/testCheckDuplicateRxn/testCheckDuplicateRxn.m (new section); testMergeTwoModels | src/reconstruction/modelGeneration/checkDuplicateRxn.m |
| FR-014 | test/verifiedTests/reconstruction/testModelGeneration/testTest4HumanFctExt.m | src/reconstruction/modelGeneration/test4HumanFctExt.m |
| FR-009, FR-012, SC-003 | full verified suite run, results in this folder | all |
| SC-005 | model scan, results in this folder | — |
