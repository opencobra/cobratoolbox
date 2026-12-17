# Feature Specification: residual fluxes must not make a loop reaction thermodynamically consistent

**Feature Branch**: `20261215-200533-thermo-residual-flux`

**Created**: 2026-12-15

**Status**: Draft

**Input**: Maintainer, 2026-12-15: "I've found this defect lets fix it in a seperate branch with its
test and push it and make a PR to the COBRA Develop", with a handover that describes the defect, a
six-reaction reproduction, a tested two-line fix and measurements on Recon3D.

## Background

`findThermoConsistentFluxSubset` decides which reactions carry a nonzero thermodynamically feasible
flux with `solution.v > 0` and `solution.v < 0`. Its comment says `optCardThermo` has already set
small fluxes to zero. That does not hold when the repaired flux is accepted
(`param.acceptRepairedFlux = 1`, the default without forced internal reactions, and what
`checkModelProperties` uses): `solution.v` is then the flux repaired by `cycleFreeFlux`, which
keeps values of several times the solver's feasTol, below the
`param.epsilon` of `checkModelProperties` (feasTol*10). In that case `optCardThermo` also marks every
stoichiometrically consistent, unforced reaction as thermodynamically consistent. Together, a
reaction that can only run around a closed loop is reported as thermodynamically flux consistent.

Visible symptom: in the output of `checkModelProperties`, the thermodynamically flux consistent
reactions equal the flux consistent ones for every model; the thermodynamic stage removes nothing.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A reaction that can only run around a closed loop is not thermodynamically flux consistent (Priority: P1)

A user checks a model. A reaction whose only flux is around a closed cycle of internal reactions is
reported as flux consistent and as not thermodynamically flux consistent.

**Why this priority**: the result is wrong without any warning, and tables built from it (the
ReconXKG consistency reports) overstate the thermodynamically consistent part of every network.

**Independent Test**: a six-reaction model with a path `EX_A -> R1 -> EX_D` and a loop
`A -> B -> C -> A`: the three loop reactions are flux consistent and not thermodynamically flux
consistent; R1 and the two exchanges are both.

**Acceptance Scenarios**:

1. **Given** the loop model, **When** `checkModelProperties` runs, **Then**
   `thermoFluxConsistentRxnBool` is true for EX_A, EX_D and R1 and false for LOOP1 to LOOP3, while
   `fluxConsistentRxnBool` is true for all six.
2. **Given** the loop model, **When** it runs with several random seeds, **Then** the booleans are
   the same for each.
3. **Given** a flux below `param.epsilon` in magnitude, **When** the nonzero fluxes are identified,
   **Then** it counts as zero, for the flux used in the result and for the unrepaired flux used in
   the printed fractions.

### Edge Cases

- A model without a loop: its result is unchanged (the existing small-network checks of
  `testCheckModelProperties`).
- The two known defects of the same stage (counts that vary between runs; the error at line 641 for
  some seeds) are not in scope; whether the fix changes them is checked and recorded.
- `thermoKernel` also calls `optCardThermo` and reads its flux; it is not changed here.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: `findThermoConsistentFluxSubset` MUST treat a flux as nonzero only when its magnitude
  is at least `param.epsilon`, the same value it passes to `optCardThermo`.
- **FR-002**: The same threshold MUST apply to the unrepaired flux used for the printed fractions.
- **FR-006**: Without `param.epsilon`, the default MUST be above the residue: `feasTol*10`, the value
  that `checkModelProperties`, `XomicsToModel` and `thermoKernel` use for the same quantity. With the
  former default, `feasTol`, the loop model is still reported wrongly. A test MUST cover a call
  without `param.epsilon`.
- **FR-003**: No interface, option or output field changes.
- **FR-004**: A test MUST assert the invariant of User Story 1 on the loop model, fail before the
  fix and pass after it, for more than one seed.
- **FR-005**: The existing tests of `checkModelProperties` MUST still pass, and the registry of
  known defects MUST be regenerated, not edited by hand.

## Success Criteria *(mandatory)*

- **SC-001**: On the loop model the three loop reactions are reported as not thermodynamically flux
  consistent, for every seed tried.
- **SC-002**: `testCheckModelProperties` passes by name with the new section; it fails at that
  section on the code before the fix.
- **SC-003**: The pull request states what changes for users, with the Recon3D figures of the
  handover (8,836 to 8,748 thermodynamically flux consistent reactions).

## Assumptions

- The fix goes into `findThermoConsistentFluxSubset` (the change the maintainer's handover tested),
  not into `optCardThermo`: changing the flux `optCardThermo` returns would also change
  `thermoKernel`, which has no test yet.
- `findThermoConsistentFluxSubset` has no test file of its own yet (blocked in the back-fill
  ledger). The regression case is added to `testCheckModelProperties.m`, whose function shows the
  symptom and already pins this stage on small networks; the function's own test file comes with
  the back-fill.
- The Recon3D figures are the handover's; they are not re-measured here.
