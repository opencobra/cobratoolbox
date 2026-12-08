# Feature Specification: Conserved moiety formulas on a model with real data

**Feature Branch**: `20261121-014415-fix-moiety-formula-prereqs`

**Created**: 2026-11-21

**Status**: Draft

**Input**: User description: "Fix three defects in the conserved-moiety and atom-mapping code paths that together make estimateMoietyFormulas and buildAtomTransitionMultigraph unusable on a model with real data."

## User Scenarios & Testing *(mandatory)*

A conserved moiety is a set of atoms that no reaction splits, so it has a chemical formula and
therefore a mass. Those masses are what let a modeller weight a quantity by how much matter is
moving rather than by reaction rate alone. The toolbox has two routes to them — from the atom
transition multigraph, and directly from a model's moiety matrix with `estimateMoietyFormulas` — and
on a real model neither route runs to completion. Each of the three defects below is a hard stop: an
error, not a wrong answer.

They were found while computing moiety formulas for iDopaNeuroC: 1,240 metabolites, 1,907 reactions,
104 moieties in `model.L`, 1,599 atom-mapped reactions available.

### User Story 1 - A malformed rxnfile is reported, not fatal (Priority: P1)

A modeller builds an atom transition multigraph from a directory of rxnfiles. Some rxnfiles violate
elemental conservation. The modeller expects to be told which ones, and to get a graph from the rest.

**Why this priority**: it costs the most time. The run aborts on the first bad file, so each bad
file is found by a separate full run; on the iDopaNeuroC corpus more than 50 rxnfiles trigger it.
The condition the code means to *report* is what kills the run.

**Independent Test**: call the rxnfile checker on a directory holding one rxnfile that violates
elemental conservation and one that does not; the call returns, and the message names the offending
reaction.

**Acceptance Scenarios**:

1. **Given** a directory with an rxnfile whose substrate and product atom elements do not match,
   **When** the rxnfile checker is called, **Then** it returns normally, records that reaction as
   not element-matching, and prints a message naming that reaction and its formula.
2. **Given** a directory where several rxnfiles violate elemental conservation, **When** the atom
   transition multigraph is built, **Then** every one of them is reported and the graph is built
   from the well-formed remainder, in a single run.

### User Story 2 - The elemental matrix can be constructed at all (Priority: P1)

A modeller asks for the elemental composition of a model's metabolites, which is the input the
moiety formula estimator needs.

**Why this priority**: without it there is no route to moiety formulas from `model.L`. The function
cannot run for anyone, on any model, in a clean clone.

**Independent Test**: ask for the elemental matrix of a single formula in a clean clone; a matrix
and a list of element symbols come back.

**Acceptance Scenarios**:

1. **Given** a clean clone of the repository, **When** the elemental matrix of `C6H12O6` is
   requested, **Then** a matrix and the element symbols are returned, with no missing-file error.
2. **Given** metabolite charges are supplied as well, **When** the elemental matrix is requested,
   **Then** the electron column is computed as documented.

### User Story 3 - A model with unknown formulas is accepted (Priority: P2)

A modeller asks for the elemental matrix of a genome-scale model in which some metabolites have no
formula. Real models have these, and the toolbox already marks them.

**Why this priority**: it blocks every real model, but is only reached once Story 2 is fixed.

**Independent Test**: count the atoms of an element in an empty formula; the answer is zero rather
than an error.

**Acceptance Scenarios**:

1. **Given** a metabolite whose formula is the empty string, **When** the atoms of an element in it
   are counted, **Then** the result is 0 and no error is raised.
2. **Given** a model in which some metabolites have no formula, **When** the elemental matrix of its
   formulas is requested, **Then** the rows for those metabolites are zero and no error is raised.

### Edge Cases

- A formula that is only whitespace counts as unknown, not as a parse failure.
- A reaction whose rxnfile carries no atom transitions is unaffected: the element-matching branch
  runs only when transitions are present.
- Reporting a malformed rxnfile must not change which rxnfiles are *accepted*. The element-matching
  flag already recorded the condition correctly before the message was reached.
- Whether a moiety's estimated formula is chemically sensible is a property of the model's own
  moiety matrix, not of these defects, and is out of scope.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The rxnfile checker MUST report an rxnfile that violates elemental conservation and
  continue, rather than raising. The message MUST name the reaction using the identifier already in
  scope, and the reaction formula obtained as the other diagnostics in that loop obtain it.
- **FR-002**: Building the atom transition multigraph MUST complete over a directory containing
  malformed rxnfiles, reporting each and using the well-formed remainder.
- **FR-003**: The element and atomic-number reference data that the elemental matrix builder loads
  MUST be present in the repository, so the builder runs in a clean clone with no external file.
- **FR-004**: Counting the atoms of an element in an empty or whitespace-only formula MUST return 0
  and MUST NOT raise.
- **FR-005**: The elemental matrix builder MUST accept a formula list containing unknown formulas
  and return zero rows for them.
- **FR-006**: Behaviour on well-formed input MUST be unchanged for all three functions. These are
  failure-path fixes only.
- **FR-007**: Each defect MUST have a regression test that fails on the parent commit and passes
  after the fix.

### Key Entities

- **rxnfile**: an MDL RXN file naming a reaction's atom transitions; well formed or not.
- **Elemental matrix**: metabolites by elements, the atom count of each element in each metabolite.
- **Moiety matrix**: metabolites by moieties, the copies of each conserved moiety in each
  metabolite; `model.L` where a model carries one.
- **Moiety formula**: the chemical formula of a conserved moiety, from which its mass follows.

## Existing Contract *(characterization mode only — delete for greenfield features)*

- **Function(s) under test**: `src/dataIntegration/chemoInformatics/RXN/checkRXNFiles.m`,
  `src/analysis/topology/conservedMoieties/constructElementalMatrix.m`,
  `src/reconstruction/modelGeneration/massBalance/numAtomsOfElementInFormula.m`
- **Current inputs / arities**: `checkRXNFiles(model, RXNFileDir)`;
  `constructElementalMatrix(metFormulas[, metCharges])`;
  `numAtomsOfElementInFormula(formula, element[, printLevel])`
- **Current outputs**: a model and a total atom-transition count; an elemental matrix and element
  symbols; an atom count.
- **Invariants & expected results**: on well-formed input the returned values are unchanged by this
  feature. On each failure path the current behaviour is an error, and that is what is replaced.
- **Coverage gap**: all three failure paths are untested. Each is reached by ordinary use of a real
  model, and none is exercised by the current suite.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: On a directory of rxnfiles containing at least one that violates elemental
  conservation, the atom transition multigraph is built in a single run. Today this needs one run
  per malformed file and never completes.
- **SC-002**: In a clean clone, the elemental matrix of a one-formula list is returned. Today this
  raises a missing-file error.
- **SC-003**: The elemental matrix of a formula list containing an empty formula is returned. Today
  this raises an index-out-of-bounds error.
- **SC-004**: On iDopaNeuroC, the elemental matrix followed by the moiety formula estimator returns
  one formula per moiety, with no error.
- **SC-005**: Each of the three regression tests fails on the parent commit and passes on this
  branch.
- **SC-006**: No test that passes before this feature fails after it.

## Assumptions

- ~~The element and atomic-number reference data was lost rather than removed on purpose.~~
  **Settled, no longer an assumption.** It was tracked and was deleted by commit `008e0e4f5`
  (2020-10-31, "optimizeCbModel supports optimizeCardinality"), which also moved three other files
  in that directory into `old/`. The deletion was collateral to that reorganisation: the commit is
  about something else, nothing was moved in its place, and `constructElementalMatrix.m` was left
  loading it. Restoring the same 741-byte file (md5 `93caf19f1b54a5d24aa4f6d3f589ba99`, identical
  in the pre-2020 copies and in the parent commit) returns the directory to a working state.
- Reporting rather than erroring is the intended behaviour of the element-conservation branch: the
  surrounding code records the condition in a flag, and every other branch in that loop reports and
  continues.
- An empty formula means the composition is unknown, and zero is the right count on it. A caller
  needing to tell "unknown" from "none" already has the model's missing-formula flags.
- The working tree already held a candidate fix for the first two defects, made before this feature
  existed. It has been set aside and is folded in here rather than kept outside the process.

## Traceability

| Acceptance criterion | Discharging test | src/<domain>/ function under test |
|----------------------|------------------|-----------------------------------|
| US1-1 / FR-001 | testCheckRXNFiles, malformed-rxnfile case, under test/verifiedTests/dataIntegration/testChemoInformatics/ | src/dataIntegration/chemoInformatics/RXN/checkRXNFiles |
| US1-2 / FR-002 | testCheckRXNFiles, mixed-directory case | src/dataIntegration/chemoInformatics/RXN/checkRXNFiles |
| US2-1 / FR-003 | testConstructElementalMatrix, clean-clone case, under test/verifiedTests/analysis/testTopology/ | src/analysis/topology/conservedMoieties/constructElementalMatrix |
| US2-2 / FR-003 | testConstructElementalMatrix, charges case | src/analysis/topology/conservedMoieties/constructElementalMatrix |
| US3-1 / FR-004 | testNumAtomsOfElementInFormula, empty-formula case, under test/verifiedTests/reconstruction/testModelGeneration/ | src/reconstruction/modelGeneration/massBalance/numAtomsOfElementInFormula |
| US3-2 / FR-005 | testConstructElementalMatrix, missing-formula case | src/analysis/topology/conservedMoieties/constructElementalMatrix |
| FR-006 | the existing suite, unchanged | — (no source function) |
| FR-007 | each test above fails on the parent commit | — (no source function) |
