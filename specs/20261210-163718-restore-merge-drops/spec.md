# Feature Specification: Restore the code a merge dropped

**Feature Branch**: `20261210-163718-restore-merge-drops` (from `upstream/develop` at `e431755b2`)

**Created**: 2026-12-10

**Status**: Draft

**Input**: User description (maintainer, 2026-12-10): "prepare the fix as its own branch and PR and use
the speckit. use the spec kit commands yourself". The diagnosis that precedes it: the CI report of
#2738 has 41 failures, against one before that merge.

## Background

On 2026-12-08, commit `8ff6ab99f` merged opencobra `develop`, which then held #2730, #2733, #2734,
#2735 and #2737, into the maintainer fork's `develop` for #2738. Seven files conflicted. A
recomputation of the merge (`git merge-tree` on the same two parents) shows that the files
without a conflict equal the automatic merge. In five of the seven conflicted files, the hand
resolution dropped one side's change:

| File | Dropped | Side | Effect |
|---|---|---|---|
| `src/analysis/exploration/findRxnIDs.m` | the second half of the function: the second output `listIndex` for a list of more than one ID, the expansion of duplicated IDs, the local function `warnDuplicates` | opencobra (#2733) | 37 tests fail with 'Output argument "listIndex" ... not assigned' |
| `src/analysis/wholeBody/PSCMToolbox/setConstraints/physiologicalConstraintsHMDBbased.m` | the closing block that gives every `ExclList` reaction the bounds of the input model | opencobra (#2737) | `testPhysiologicalConstraintsHMDBbased` fails |
| `src/base/io/BiGG/listBiGGModels.m`, `src/reconstruction/refinement/changeGeneAssociation.m` | the explicit function terminators | fork (RunMat compatibility) | none in MATLAB; the RunMat compatibility of these two files is lost |
| `test/known-defects.md` | the generated registry was merged by hand | both | it lists defects that are fixed and lacks about 130 that are recorded |

In the other two conflicted files, `removeRxns.m` and `loadBiGGModel.m`, both sides' changes are
present.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Reaction lookups work again (Priority: P1)

A user or a toolbox function asks `findRxnIDs` for the positions of several reactions, with both
outputs, as `changeRxnBounds` and others have done since #2733. Today this stops with an error;
after this fix it returns the positions and the list index, as #2733 specified.

**Why this priority**: 37 of the 41 failing tests, and every workflow that changes bounds by
reaction name (FBA set-ups, gene deletion, OptKnock, SteadyCom, the microbiome tests), go through
this call.

**Independent Test**: `testFindRxnIDs` and the 36 other tests that failed with this error pass.

**Acceptance Scenarios**:

1. **Given** a model and a list of two or more reaction IDs, **When** `[rxnID, listIndex] =
   findRxnIDs(model, rxnList)` is called, **Then** `listIndex` is returned, with the size of
   `rxnID`.
2. **Given** a model whose `rxns` hold an ID twice, **When** that ID is requested, alone or in a
   list, **Then** every position is returned and the warning `COBRA:findRxnIDs:duplicateRxnIDs`
   names it, as before the merge.
3. **Given** any input, **When** `findRxnIDs` is called, **Then** the result equals that of the
   opencobra `develop` version before the merge (`0980528a4`).

---

### User Story 2 - Excluded reactions keep their bounds (Priority: P2)

A user passes `ExclList` to `physiologicalConstraintsHMDBbased`. The help promises that these
reactions keep the bounds of the input model; #2737 made this true, and the merge undid it.

**Why this priority**: one failing test, but a silent wrong result for every user of `ExclList`.

**Independent Test**: `testPhysiologicalConstraintsHMDBbased` passes.

**Acceptance Scenarios**:

1. **Given** an `ExclList` reaction that a branch would constrain, **When** the function runs,
   **Then** its lower and upper bounds equal those of the input model.
2. **Given** no `ExclList`, **When** the function runs, **Then** the result is the same as on
   `upstream/develop` now.

---

### User Story 3 - Both sides of the merge are kept, and the registry is current (Priority: P3)

A maintainer reading the merged code finds every change of both sides, and the defect registry
matches the test headers it is generated from.

**Why this priority**: no test fails because of it, but the fork's RunMat work and the registry's
single-source rule (Principle X) are otherwise silently undone.

**Independent Test**: the function terminators are present in the two files; the registry
generator's check passes.

**Acceptance Scenarios**:

1. **Given** `listBiGGModels.m` and `changeGeneAssociation.m`, **When** they are read, **Then**
   every function in them ends with `end`, and their behaviour is unchanged.
2. **Given** the test headers, **When** the registry generator runs in check mode, **Then** it
   reports no invalid entry and no difference.

### Edge Cases

- A single requested ID that occurs twice: the duplicate warning must work, because it calls the
  local function the merge removed.
- `ExclList` given as a row cell, or with names not in the model: as on the opencobra side before
  the merge.
- A test header without a "Known defects" section stops the registry generator: the three
  headers that lack one get "None found.", because no defect was recorded for them.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: `findRxnIDs.m` MUST be identical to its version on opencobra `develop` before the
  merge (`0980528a4`). The fork side changed it only by adding the function terminator, which
  that version already has.
- **FR-002**: `physiologicalConstraintsHMDBbased.m` MUST contain the closing `ExclList` block of
  #2737 again, before the function terminator. The fork's changes to the file (row separators,
  `catch` lines, the terminator) MUST be kept.
- **FR-003**: `listBiGGModels.m` and `changeGeneAssociation.m` MUST end every function with
  `end`, as the fork side did. Nothing else in them changes.
- **FR-004**: The headers of `testListBiGGModels.m`, `testLoadBiGGModel.m` and
  `testCheckModelPropertiesSkip.m` MUST have the section "Known defects documented (NOT tested,
  NOT fixed here):" with "None found.". No other line of these tests changes.
- **FR-005**: `test/known-defects.md` MUST be regenerated with the generator, not edited by hand.
- **FR-006**: No other file under `src/` or `test/` changes. Public interfaces stay as specified
  by #2733 and #2737.
- **FR-007**: Verification MUST run, on this branch, the 38 tests that failed because of the
  dropped code (list in the plan), and show that they pass. The `findRxnIDs` and
  `physiologicalConstraintsHMDBbased` tests MUST reach the coverage they had before the merge.
- **FR-008**: The audit MUST show that every file of the merge other than these five equals
  git's automatic merge or keeps both sides' changes.
- **FR-009**: The three other failures (`testGreedyExtremeRayBasis`,
  `testGreedyExtremeRayBasisResume`, `testCheckThermodynamicConsistency`) MUST be reported, not
  changed. None of their files was touched by the dropped code.

### Key Entities

- **Merge `8ff6ab99f`**: parents `22a9333bf` (fork `develop`) and `0980528a4` (opencobra
  `develop`), common base `6de698345`.
- **Defect registry** (`test/known-defects.md`): generated from the test headers.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: The 38 tests that failed because of the dropped code pass on this branch. Before
  the fix, they fail on `upstream/develop`.
- **SC-002**: After the fix, the CI report of the pull request has no failure caused by the
  dropped code. The three unrelated failures are named in the pull request.
- **SC-003**: The diff against `upstream/develop` touches only the files of FR-001 to FR-005 and
  this feature's directory.
- **SC-004**: The registry generator's check passes.

## Assumptions

- The opencobra side of each dropped block is the intended behaviour, because it was reviewed and
  merged in #2733 and #2737, and the fork side did not change that code.
- No defect is known for the two BiGG tests (feature 20261201-132830 recorded none). The defects
  of `checkModelProperties` are recorded in `testCheckModelProperties.m`, not in the skip test.
- The CI runner's gurobi differs from the machine that recorded the greedy references; that is
  for the fork maintainer, outside this fix.

## Traceability

| Acceptance criterion | Discharging test | src/<domain>/ function under test |
|----------------------|------------------|-----------------------------------|
| US1 / FR-001, scenarios 1-3 | `testFindRxnIDs` and 36 callers' tests (plan) | `src/analysis/exploration/findRxnIDs.m` |
| US2 / FR-002, scenarios 1-2 | `testPhysiologicalConstraintsHMDBbased` | `src/analysis/wholeBody/PSCMToolbox/setConstraints/physiologicalConstraintsHMDBbased.m` |
| US3 / FR-003, scenario 1 | `testListBiGGModels`, `testChangeGeneAssociation` | `src/base/io/BiGG/listBiGGModels.m`, `src/reconstruction/refinement/changeGeneAssociation.m` |
| US3 / FR-004, FR-005, scenario 2 | registry generator check — (no source function) | — (no source function) |
| FR-008 | merge audit (`verification/merge-audit.txt`) — (no source function) | — (no source function) |
