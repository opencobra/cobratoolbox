# Feature Specification: Fix the two CI failures of the certified zero flux pull request

**Feature Branch**: `20261218-204616-certify-witness-ci-fixes`

**Created**: 2026-12-18

**Status**: Draft

**Input**: Fix the two tests that fail in CI on opencobra/cobratoolbox pull request #2744
(certified zero and nonzero flux; head `cf1f85328`): `testCertifyFluxSigns` ("Assertion
failed.") and `testCycleFreeFlux` ("The regularised flux must meet the constraints."), and
deliver the fix to that pull request's branch.

## Background (measured on the merge commit CI ran, `876be440e`, gurobi 11.0.3)

The CI job log is not public, so both failures were reproduced locally.

**`testCertifyFluxSigns`** fails at line 130, `assert(rep.witnessFeasible)`, for the
barrier-without-crossover flux of e_coli_core with seed 3. The flux balances to 3.6e-9, and a
plain least-norm correction over its free entries gives a witness balanced to 7.5e-14, so a
witness exists. `certifyFluxSigns` does not find it:

1. Pass 1: the correction would move 2 entries past their bounds, so they are held fixed.
2. Pass 2: the correction solves the target rows to 3.6e-15, but some entries land past a
   bound by less than `certTol` (1e-9). They are accepted and then clipped to the bound,
   which leaves a residual of 2.04e-9 (> `certTol`) in 2 rows.
3. The drop step treats those 2 rows as rows the correction cannot satisfy and sets every
   entry in them to zero: 35 entries, including ATPS4r (135) and GLNS (167).
4. Residuals of 60 follow; later passes zero almost everything. Only ATPM, held by its lower
   bound, stays nonzero. The witness is infeasible and all 85 nonzero entries are undecided.

**`testCycleFreeFlux`** fails at line 518, section (c), which runs the regularised approach
alone (`exactZero = false`) and checks that the result meets `S*v = b` and the bounds to
`feasTol` (1e-6). The regularised problem keeps `S*v = b` as a hard constraint, solved to the
solver's own feasibility tolerance, which is also 1e-6. The check therefore has no margin:
locally the largest imbalance is 9.54e-7 with gurobi and 7.89e-7 with pdco; on CI it ends
above 1e-6. `cycleFreeFlux` itself is not at fault: this path is the behaviour from before
the pull request.

Each test stops at its first failed assertion, so the later sections of both tests have not
run on CI yet.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A feasible flux is certified even when the correction touches a bound (Priority: P1)

A user certifies the signs of a flux that balances to about 1e-9 (for example an interior-point
solution without crossover). Today, a residual created only by clipping an entry that the
correction moved a hair past its bound can wipe out the witness and leave every entry
undecided. After the fix, `certifyFluxSigns` finds the witness and certifies the entries.

**Why this priority**: it is a defect in the new function (a wrong "undecided" for every
reaction), and it is one of the two CI failures.

**Independent Test**: the e_coli_core barrier-without-crossover case of
`testCertifyFluxSigns` passes for seed 3, and the witness is feasible for many seeds and
solver thread settings.

**Acceptance Scenarios**:

1. **Given** the seed-3 barrier flux of e_coli_core, **When** `certifyFluxSigns` is called with
   `certTol = 1e-9`, **Then** the witness is feasible, balances to `certTol`, keeps the signs of
   the certified entries, and only entries with |v| <= `feasTol` are undecided.
2. **Given** a correction that moves an entry past its bound by less than `certTol`, **When**
   the correction is applied, **Then** that entry is held at its previous value and the
   correction is repeated, so no residual is created by clipping.
3. **Given** the hand-built cases of the test (bound-forced, undecided, the row that cannot be
   satisfied, coupling row, rank-deficient support, every entry at its upper bound), **When**
   they are certified after the fix, **Then** the results are those asserted today.

---

### User Story 2 - The regularised-path check of testCycleFreeFlux has a justified margin (Priority: P1)

A maintainer runs `testCycleFreeFlux` on any machine and solver version. A result that comes
from the regularised problem is checked against a tolerance with a margin over the solver's
feasibility tolerance, stated and justified in the test. A result that the function itself
guarantees to `feasTol` (the applied exact-zero LP, which `cycleFreeFlux` checks before
returning it) keeps `feasTol`.

**Why this priority**: it is the second CI failure, and it is a test defect, not a function
defect.

**Independent Test**: `testCycleFreeFlux` passes by name with gurobi for all problem types.

**Acceptance Scenarios**:

1. **Given** section (c) (`exactZero = false`), **When** the regularised flux is checked,
   **Then** it is checked to the documented regularised-path tolerance, not to `feasTol`.
2. **Given** any other result that may come from the regularised path (a fallback, or a solver
   without a basis), **When** it is checked, **Then** the same documented tolerance is used.
3. **Given** a result of the applied exact-zero LP, **When** it is checked, **Then** it is still
   checked to `feasTol`.

---

### User Story 3 - The sections that never ran on CI have a margin too (Priority: P2)

Because CI stopped both tests at their first failure, their later assertions are unproven on
CI. Every assertion that compares a solver-dependent value with a tolerance is measured,
over several random seeds and solver thread settings, and any that has no margin is fixed in
the same way, with the tolerance justified in the test.

**Why this priority**: without it, the next CI run could fail on a line that has never run
there.

**Independent Test**: a measurement script prints, for each such assertion, the worst value
seen and its tolerance; each worst value is clearly inside its tolerance after the fix.

**Acceptance Scenarios**:

1. **Given** the tolerance-based assertions of both tests, **When** they are measured over at
   least 20 seeds (where the test is random) and gurobi thread settings 1, 2, 4 and the
   default, **Then** the worst value of each is recorded with its tolerance, and none is within
   a factor of 2 of its tolerance after the fix.

### Edge Cases

- A correction that moves an entry exactly onto its bound: the entry is accepted (it is inside
  its bounds).
- Holding entries fixed can leave no free entry for a row: the correction then cannot satisfy
  that row, and the drop step applies as before.
- A row that the free entries truly cannot satisfy (the hand-built case where R3 consumes C and
  nothing produces it): only that row's entries become undecided, as today.
- Every nonzero entry at its upper bound (hand-built case): the witness still ends as the zero
  flux, feasible and certifying nothing, as today.
- The loop of passes is bounded (50 passes today); holding more entries fixed must not exhaust
  it on e_coli_core.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: `certifyFluxSigns` MUST NOT accept an entry that the correction moves outside its
  bounds by any amount; such an entry is held at its previous value and the correction is
  repeated, so that clipping cannot create a residual.
- **FR-002**: The drop step of `certifyFluxSigns` MUST keep its current behaviour for rows the
  free entries cannot satisfy. That it zeroes entries of any magnitude is recorded as an open
  issue for the pull request's author, not changed here.
- **FR-003**: `testCertifyFluxSigns` MUST pass, and its hand-built assertions MUST be unchanged.
- **FR-004**: `testCycleFreeFlux` MUST check a result that may come from the regularised path
  to a tolerance with a margin over the solver's feasibility tolerance, named and justified in
  the test (10*`feasTol`, the same factor as `cycleFreeFlux`'s default `eta`). Results the
  function guarantees to `feasTol` keep `feasTol`.
- **FR-005**: Every other tolerance-based assertion of both tests MUST be measured (User
  Story 3), and any with less than a factor of 2 of margin MUST be fixed with a justified
  tolerance or an exact check.
- **FR-006**: Public interfaces MUST stay unchanged: same inputs, outputs, report fields and
  classes of `certifyFluxSigns`; no source change to `cycleFreeFlux`.
- **FR-007**: The reproducibility checks are: both tests run by name as CI runs them (gurobi for
  all problem types), failing before the fix and passing after; the seed-3 trace; the margin
  measurement of User Story 3.
- **FR-008**: Numerical integrity: the witness of every certified result MUST still balance to
  `certTol` and meet the bounds to `certTol`; no certification may be gained by loosening
  `certTol`.
- **FR-009**: `certifyFluxSigns` MUST reach full line coverage by its test, with any uncovered
  line listed as a documented exemption (III-Coverage).
- **FR-010**: The tests of the callers of `certifyFluxSigns` (`findThermoConsistentFluxSubset`,
  `optCardThermo` through `testCheckModelProperties`) and `testCycleFreeFlux` MUST still pass;
  the known-defect registry MUST be current (`known_defects.py --check`).
- **FR-011**: The records of this feature MUST describe the work only; they MUST NOT quote the
  request that started it.
- **FR-012** (added during implementation): a model without rows MUST certify its nonzero
  entries. Found by the case written for the coverage of `localViolation`'s empty branch: with
  `model.S` of size 0 x n, `certifyFluxSigns` returned class 0 ("zero") for the nonzero fluxes
  1 and -1, because the column scale of an empty matrix is empty, so neither the certified nor
  the undecided class was assigned.
- **FR-013** (added during implementation): the clipping defect of FR-001 MUST have a
  deterministic, solver-free regression case in the test (the e_coli_core barrier case depends
  on the solver's output).

### Key Entities

- **Witness**: the corrected flux `v + Delta` that `certifyFluxSigns` builds; certifies the
  sign of each entry it keeps away from zero when it meets the rows and bounds to `certTol`.
- **Regularised-path tolerance**: the tolerance a test uses for a flux returned by the
  regularised problem of `cycleFreeFlux`.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Both tests pass by name with gurobi for all problem types; both fail before the
  fix (`testCertifyFluxSigns` locally; `testCycleFreeFlux` on CI, shown locally by its margin).
- **SC-002**: The seed-3 barrier flux gives a feasible witness with at most the entries of
  magnitude <= `feasTol` undecided.
- **SC-003**: Over 20 seeds x 4 thread settings of the barrier-without-crossover case, the
  witness is feasible in every run, and every assertion of section (b) holds.
- **SC-004**: The worst measured value of each tolerance-based assertion is within half of its
  tolerance.
- **SC-005**: `certifyFluxSigns` reaches full line coverage, exemptions documented.
- **SC-006**: The callers' tests pass and `known_defects.py --check` reports the registry
  current.

## Assumptions

- The CI image runs a different gurobi version or hardware; it cannot be reproduced exactly, so
  variation is emulated with seeds and thread settings, and the tolerance is justified from the
  formulation rather than from one measurement.
- The CI failure of `testCertifyFluxSigns` is at line 130 or another line of section (b): the
  CI message gives no line. The fix and the measurement cover the whole section.
- The pull request allows edits by maintainers, so the fix is pushed to its head branch; if the
  push is refused, it goes to the maintainer's fork with a new pull request.
- The worktree's submodule folders are links to the main checkout and are never staged.

## Traceability

| Acceptance criterion | Discharging test | src/<domain>/ function under test |
|----------------------|------------------|-----------------------------------|
| US1 / FR-001, FR-002, FR-003, FR-008, FR-009, SC-002, SC-003, SC-005 | testCertifyFluxSigns (test/verifiedTests/analysis/testFBA/) | src/analysis/FBA/certifyFluxSigns.m |
| US2 / FR-004, FR-006, SC-001 | testCycleFreeFlux (test/verifiedTests/analysis/testThermo/) | src/analysis/thermo/thermoFBA/cycleFreeFlux.m |
| US3 / FR-005, SC-004 | margin measurement script (verification/) over both tests | src/analysis/FBA/certifyFluxSigns.m, src/analysis/thermo/thermoFBA/cycleFreeFlux.m |
| FR-010, SC-006 | testCheckModelProperties, testCycleFreeFlux; known_defects.py --check | src/analysis/thermo/findThermoConsistentFluxSubset/, optCardThermo |
| FR-007 | runs by name, before and after (verification/) | — |
| FR-011 | review of the records before commit | — (no source function) |
