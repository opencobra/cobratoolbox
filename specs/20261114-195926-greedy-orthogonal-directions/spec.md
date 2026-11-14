# Feature Specification: Orthogonally biased random directions in greedyExtremeRayBasis

**Feature Branch**: `20261114-195926-greedy-orthogonal-directions`

**Created**: 2026-11-14

**Status**: Draft

**Input**: User description: "Modify greedyExtremeRayBasis
(src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m) so that the randomly chosen directions
it uses to find each new extreme ray are biased toward directions orthogonal to the basis vectors already
accepted, instead of being drawn uniformly at random. The bias matters most for the last basis vectors, where
the purely random approach slows down sharply and sometimes stalls because most random directions lie almost
entirely in the span of the existing basis and so produce rays that are rejected. Prior related features:
20261003-132730-greedy-recon3d-stall, 20260914-204640-greedy-left-nullspace-conditioning,
20261025-235131-greedy-initial-basis, 20261106-213424-greedy-basis-reconcile."

## Background

`greedyExtremeRayBasis` builds a non-negative basis of a nullspace one extreme ray at a time:

1. It draws a random objective and solves an LP.
2. It accepts the optimal vertex only if it meets the accuracy target and raises the rank of the rays held.

What it does now:

- **Objective**: uniform on [0,1] in every coordinate. From the second ray onward, the coordinates where the
  accepted rays already have support are zeroed.
- **On a stall**: after 5 consecutive failures, the search switches to a single deterministic *targeted
  objective*. This is the leading singular vector of the part of the nullspace that the held rays do not
  span, with one sign retry (features 20261025-235131 and 20261003-132730).

The weakness is at the end of the search, when only a few directions are still unspanned:

- **Wasted solves**: an objective drawn uniformly has almost all of its weight in the already-spanned
  subspace. Its vertex is usually one already held, or a dependent combination of held rays. Every such
  failure costs a full LP solve, and at least 5 are spent before the targeted objective fires.
- **Repetition**: the targeted objective is deterministic. When its vertex is rejected, the next attempts
  repeat the same objective or fall back to uniform draws. On large models such as Recon3D, the last rays dominate run time, and a run can exhaust `maxNewBasisTime`
  and restart. A stall on the whole-body
  model of variationalKinetics feature 089 was observed too, but it was structural (see Clarifications).
- **Measured** (feature 20261025-235131): at a basis stalled at 98 of 105 rays, a fresh uniform objective
  gave a new independent ray in 0 of 40 trials. An objective aimed at the unspanned part gave one in 40 of
  40.

This feature closes the gap between those two extremes. Random objectives stay random, so that coverage is
diverse and different seeds explore different vertices. Their randomness is concentrated in the directions the
basis does not yet span, and that concentration grows as the basis fills.

## Clarifications

### Session 2026-11-14

- Q: Should the bias be on by default? → A: Yes, on by default. It is documented as a CHANGE OF DEFAULT
  NUMERICAL BEHAVIOUR note, and a `param` field turns it off for bit-for-bit reproduction of earlier runs.
- Q: Which benchmark proves the stall fix (SC-002)? → A: The Recon3D internal matrix, with `maxNewBasisTime`
  set low enough that the unbiased search restarts on its last rays. The Harvey whole-body stall at 2,206 of
  2,212 rays is structural (no full-rank non-negative basis exists; variationalKinetics exploration M1), so it
  is not a benchmark for this feature.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Finish the last rays without stalling (Priority: P1)

A modeller computes the left nullspace basis of a genome-scale or whole-body stoichiometric matrix. The search
finds the last few rays about as quickly per ray as the earlier ones, instead of spending most of its time and
LP solves on them or exhausting `maxNewBasisTime` and restarting.

**Why this priority**: the late-stage slowdown is the reported problem. It decides whether large models finish
at all within a time budget.

**Independent Test**: run the search on the benchmark models (see Assumptions), with and without the bias, for
several seeds. Compare the LP solves and wall time spent on the last 10% of rays, and the number of restarts.

**Acceptance Scenarios**:

1. **Given** the Recon3D internal matrix (left nullity 251), **When** the basis is computed with the bias,
   **Then** it is `'complete'`, and the median LP solves spent on the last 10% of rays is lower than without
   the bias (SC-001).
2. **Given** the Recon3D internal matrix with `maxNewBasisTime` set so that the unbiased search restarts on its
   last rays, **When** it is run with the bias under the same budget, **Then** it completes with no restart
   (SC-002).

---

### User Story 2 - Correctness and diagnostics unchanged (Priority: P1)

Every guarantee the function already makes still holds with the bias:

- every returned ray meets `status.acceptanceTarget`;
- `Zpos` is non-negative;
- the `status` fields and the outcome classification are unchanged;
- left and right modes are symmetric;
- `param.initialBasis` and `param.checkpointFile` behave as documented.

**Why this priority**: the function feeds rank determinations (moietyRank). A faster but less accurate basis
would be a regression.

**Independent Test**: the existing `testGreedyExtremeRayBasis`, `testGreedyExtremeRayBasisResume`,
`testCheckNullspaceBasis` and `testNullspaceAccuracyTarget` pass with the bias active.

**Acceptance Scenarios**:

1. **Given** any input on which the current function returns `'complete'`, **When** it runs with the bias,
   **Then** it returns `'complete'` with the same `raysExpected`, every row within the acceptance target, and
   a non-negative basis.
2. **Given** right mode, **When** the bias is active, **Then** the guarantees hold identically to left mode.

---

### User Story 3 - Reproduce the previous behaviour on request (Priority: P2)

A user who must reproduce a basis computed before this change can turn the bias off. They then get exactly the
previous sequence of objectives and rays for a given random seed.

**Why this priority**: constitution backward-compatibility (Principle I). Earlier features in this function
documented each change of default numerical behaviour the same way.

**Independent Test**: with the bias off and a fixed seed, the returned `Zpos` is bit-for-bit identical to the
pre-change function's output on a fixture.

**Acceptance Scenarios**:

1. **Given** a fixed random seed and the bias disabled, **When** the function runs on a fixture, **Then**
   `Zpos`, `status.raysFound`, `status.nTargetedObjectives` and the count of random draws equal the pre-change
   recorded values.

---

### User Story 4 - See whether the bias helped (Priority: P3)

The user can tell from `status`, without parsing console text, how many objectives were biased. The
per-ray bias weight is printed at `printLevel > 1`. A slow run can then be attributed to the sampling or to something else.

**Independent Test**: `status` reports the number of biased objectives. It is 0 when the bias is off, and
positive on a run that used it.

**Acceptance Scenarios**:

1. **Given** a run with the bias on, **When** it returns, **Then** `status` reports how many objectives were
   biased, and that number is greater than 0 whenever any ray was searched for.

### Edge Cases

- **No rays held yet** (first ray, or a restart with no kept supplied vectors): the unspanned subspace is the
  whole nullspace, so the bias has nothing to concentrate on. The draw is the current uniform draw.
- **Supplied `initialBasis` that already spans the nullspace**: no LP is solved, as now.
- **Ill-conditioned held rays** (the Gram matrix is nearly singular, as in the existing `rcond < eps` guard in
  the targeted objective): the bias falls back to the unbiased draw, never to an error.
- **The unspanned part is numerically empty** while the rank target says rays are missing (the rank estimate
  is an estimate): fall back to the unbiased draw, and let the existing shortfall classification report the
  outcome.
- **The bias produces an objective with no positive part** (all weight negative before the shift to
  non-negative): fall back to the unbiased draw for that attempt.
- **Very large operative matrices** (the nullspace basis has more elements than `maxElementsForSpectrum`): the
  unspanned directions cannot be computed cheaply, so the bias is not initialised. The run is unbiased, and
  `status` reports this (`'notInitialised'`).
- **Structural shortfall** (no full-rank non-negative basis exists, as on the Harvey whole-body matrix): the bias
  cannot create rays that do not exist. The outcome and `shortfallKind` MUST be the same as without the bias, and
  the time to reach them MUST NOT increase beyond the budget.
- **Restarts**: after a restart from fresh randomness the bias restarts too, from the rays retained.
- **Paired solver comparison** (`param.compareSolvers`): every solver receives the same biased objective.

## Requirements *(mandatory)*

### Functional Requirements

**Sampling**
- **FR-001**: When at least one ray is held and rays are missing, the random objective for the next candidate
  MUST be drawn so that its component in the subspace not yet spanned by the held rays is larger, in
  expectation, than for the current draw. The draw MUST still be random: two draws with different random
  states MUST in general differ.
- **FR-002**: The strength of the bias MUST increase as the fraction of rays found increases. It MUST be
  weakest early in the search and strongest for the last rays.
- **FR-003**: The biased objective MUST be non-negative, like every objective the function passes to the LP.
  The existing zeroing of covered metabolites MUST keep applying to the unbiased part of the draw.
- **FR-004**: The existing stall remedies are kept: the targeted objective after `nfailMax` failures, the sign
  retry, and restarts on `maxNewBasisTime`. The bias acts before them and between them, and MUST NOT disable
  them.

**Correctness**
- **FR-005**: Acceptance MUST be unchanged:
  - the same accuracy target and rank test;
  - non-negativity of `Zpos`;
  - every `status` field documented today keeps its meaning;
  - left/right symmetry;
  - the semantics of `initialBasis` and `checkpointFile`.

**Interface and reproducibility**
- **FR-006**: The bias MUST be controllable through a documented `param` field, without changing the
  function's signature. The default is ON. This is a documented change of default numerical behaviour,
  like the three earlier NOTE entries in the help text. With the bias off, the function MUST consume the random stream and return results
  exactly as before this feature (US3).
- **FR-007**: `status` MUST report the number of objectives that were biased (US4). The field MUST be present
  on every call and equal 0 when the bias is off.
- **FR-008**: The help text MUST document the bias, its parameter and default, the new `status` field, and, if
  the default changes, a CHANGE OF DEFAULT NUMERICAL BEHAVIOUR note in the same style as the existing ones.

**Verification**
- **FR-009**: The narrowest checks MUST be:
  - a small fixture whose last rays the unbiased search finds slowly, so the bias is visibly exercised;
  - a fixed-seed bit-for-bit check with the bias off;
  - the existing greedy and nullspace tests.
- **FR-010**: Performance claims MUST be measured with several seeds and reported as medians with the spread,
  in LP solves and in wall time. Solver status strings and residual scale labels MUST be preserved exactly.
- **FR-011**: Extra computation per objective MUST be bounded: on Recon3D, at most 10% of the mean time of one
  LP solve, measured.

### Key Entities

- **Held rays**: the rays accepted so far, including kept supplied vectors.
- **Unspanned subspace**: the part of the requested nullspace orthogonal to the span of the held rays. Its
  dimension is the number of rays still missing (by the rank estimate).
- **Bias strength**: a number from 0 (current uniform draw) to 1 (all random weight in the unspanned
  subspace). It is a function of the fraction of rays found.
- **Biased objective**: a random draw whose weight is concentrated in the unspanned subspace, made
  non-negative.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: On the Recon3D internal matrix, left mode, over 5 seeds:
  - the median number of LP solves spent on the last 10% of rays falls by at least 50% with the bias. This is
    measured by a tail run: the first 90% of a complete basis is supplied as `initialBasis`, and the LP
    solves needed for the rest are counted (research R1);
  - median total wall time does not increase.
- **SC-002**: On the Recon3D internal matrix, left mode, `maxNewBasisTime` is set, and recorded, at a value where
  the unbiased search restarts on its last rays in at least 3 of 5 seeds. Under that budget, the biased search
  completes with no restart in at least 4 of 5 seeds.
- **SC-003**: Across all benchmark runs, every returned basis meets `status.acceptanceTarget` and is
  non-negative, and the outcome is `'complete'` whenever the unbiased search's outcome was `'complete'`.
- **SC-004**: With the bias off and a fixed seed, the returned `Zpos` is bit-for-bit identical to the
  pre-change function on the fixture.
- **SC-005**: `testGreedyExtremeRayBasis`, `testGreedyExtremeRayBasisResume`, `testCheckNullspaceBasis` and
  `testNullspaceAccuracyTarget` pass under the default setting, in both left and right mode where they test
  it.
- **SC-006**: The per-objective overhead of the bias is at most 10% of the mean LP solve time on Recon3D
  (FR-011).

## Assumptions

- **Benchmarks**:
  - the Recon3D internal matrix used by feature 20261003-132730 (5824 x 8748, left nullity 251);
  - iDopaNeuroC (the test model of the greedy tests);
  - The Harvey whole-body model (variationalKinetics feature 089) is not a benchmark: its stall is structural
    (clarification 2026-11-14).
- **Solvers**: gurobi is the default LP solver for this function (`param.solver`) and is used for the
  benchmarks.
- **Unspanned directions**: the nullspace basis `Z` the function already computes once is reused to obtain
  them, as the targeted objective already does. No new nullspace computation per ray.
- **Shape of the ramp**: the bias strength ramps with the fraction of rays found. Its exact form is a plan
  decision, informed by measurement.
- **Scope**: `greedyExtremeRayBasis.m`, its tests, and its help text. Callers (moietyRank and others) are not
  modified.

## Traceability

| Requirement / scenario | Test | Source |
|---|---|---|
| US1, FR-001, FR-002, SC-001, SC-002 | benchmark script + recorded results in this feature directory | greedyExtremeRayBasis.m |
| US2, FR-003, FR-004, FR-005, SC-003, SC-005 | testGreedyExtremeRayBasis, testGreedyExtremeRayBasisResume, testCheckNullspaceBasis, testNullspaceAccuracyTarget | greedyExtremeRayBasis.m |
| US3, FR-006, SC-004 | testGreedyExtremeRayBasis (fixed-seed, bias off) | greedyExtremeRayBasis.m |
| US4, FR-007 | testGreedyExtremeRayBasis | greedyExtremeRayBasis.m |
| FR-008 | help text review | greedyExtremeRayBasis.m |
| FR-011, SC-006 | benchmark script | greedyExtremeRayBasis.m |
