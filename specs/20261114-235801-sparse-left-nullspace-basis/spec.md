# Feature Specification: Sparsest non-negative left nullspace basis from greedyExtremeRayBasis

**Feature Branch**: `20261114-235801-sparse-left-nullspace-basis`

**Created**: 2026-11-14

**Status**: Draft

**Input**: User description: "Follow up feature tested on Harvey to aim for the most sparse nonnegative left null
space basis." It follows feature 20261114-195926-greedy-orthogonal-directions. The function is
`greedyExtremeRayBasis` (src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m).

## Background

`greedyExtremeRayBasis` returns a non-negative basis `Zpos` of a nullspace, one extreme ray at a time. Each
candidate is a vertex of an LP, so each accepted ray is already support-minimal: no non-negative vector in the
nullspace has a support strictly inside it. A basis can still be dense, though, because the search accepts
whichever independent vertex its random objective happens to reach. The sparsity of the basis is therefore
decided by **which** extreme rays are chosen, not by how each is computed.

Why sparsity matters: in a sparse non-negative left nullspace basis each row reads as a small conserved moiety
or pool. Sparse rows are easier to interpret, cheaper to store and use (moietyRank, conservation analysis), and
better conditioned in the rank determinations that consume them.

The structure to use:
- The extreme rays, with linear independence, form a matroid.
- A minimum-weight basis of a matroid, with a ray's weight = its number of non-zeros, is found exactly by a
  greedy choice in increasing weight.
  - So a search that adds, at each step, the sparsest extreme ray independent of those held returns a basis
    with the smallest total number of non-zeros.
  - The same basis also has the smallest possible largest row support.
- Finding the sparsest independent ray at each step is the hard part: in general it is a cardinality
  minimisation. The existing COBRA cardinality tools (`optimizeCardinality`,
  `minCardinalityConservationRelaxationVector`, `findMinimalLeakageModeMet`) take hours per call on the whole
  Harvey network (variationalKinetics exploration 20261103-195853, M4).
  - The feature therefore aims for the sparsest basis. It does not certify a global minimum on Harvey. It does
    prove optimality on fixtures small enough to enumerate every extreme ray.

The Harvey whole-body model (variationalKinetics exploration 20261103-195853):
- **Raw 1.04c internal N** (58,060 x 78,481): left nullity 2,212, but non-negative vectors reach only 2,206
  dimensions, so a complete non-negative basis does not exist (M1). The current search took 6,492 s to reach
  2,206 rays.
- **Prepared consistent instance** (`prepareHarveyConsistentModel`: 20 elementally imbalanced reactions
  removed, the biomass-pool reactions external, 3 identical row pairs lumped; E26-E28): 57,974 x 78,375, left
  nullity 2,215, and a complete non-negative basis exists.
- **Orthogonal bias**: on both instances, `nVar*d` (about 1.3e8) exceeds `maxElementsForSpectrum` (1e8), so
  feature 20261114-195926's bias is not initialised, and the search runs unbiased.

## Clarifications

### Session 2026-11-15

- Q: Should the sparsity aim be on by default? → A: Yes, on by default. It is documented as a CHANGE OF
  DEFAULT NUMERICAL BEHAVIOUR note, and a `param` field turns it off for bit-for-bit reproduction of earlier
  runs.
- Q: How much extra wall time is acceptable on prepared Harvey? → A: At most 2x the time without the aim
  (SC-005). Because the aim is on by default, the same bound applies on Recon3D (SC-007).
- Q: What sparsity improvement counts as success? → A: Measure first, then set. The plan measures the current
  basis weight on prepared Harvey, and a lower bound where one is obtainable. The SC-001 margin is then fixed
  from those numbers and approved at Gate 2. It must be a strict reduction.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A sparse basis on Harvey (Priority: P1)

A modeller computes the non-negative left nullspace basis of the prepared Harvey whole-body matrix and asks for
a sparse one. The basis returned is complete (2,215 rays), as accurate as now, and has substantially fewer
non-zeros than the basis the current search returns.

**Why this priority**: it is the request. Harvey is the largest model the function serves, and its basis is the
densest and the hardest to interpret.

**Independent Test**: compute the basis of the prepared Harvey matrix with and without the sparsity aim, and
compare the total number of non-zeros, the largest row support, completeness, accuracy and wall time.

**Acceptance Scenarios**:

1. **Given** the prepared Harvey internal matrix (left nullity 2,215), **When** the basis is computed with the
   sparsity aim, **Then** it is `'complete'`, every row meets `status.acceptanceTarget`, it is non-negative,
   and its total number of non-zeros is recorded against the baseline (SC-001, as decided at Gate 2).
2. **Given** the raw Harvey 1.04c internal matrix (structural shortfall), **When** the basis is computed with
   the sparsity aim, **Then** the outcome and `shortfallKind` are the same as without it (`'incomplete'`,
   `'structural'`), and the 2,206 rays found are no denser in total than without it.

---

### User Story 2 - The sparsest basis where it can be checked (Priority: P1)

On a model small enough that every extreme ray of the non-negative left nullspace can be enumerated, the basis
returned with the sparsity aim has the minimum possible total number of non-zeros.

**Why this priority**: on Harvey the global optimum cannot be certified, so exactness must be shown where
it can be.

**Independent Test**: enumerate every extreme ray of a fixture. Compute the minimum-weight basis by the greedy
rule in increasing support size, and compare its total non-zeros with the function's output.

**Acceptance Scenarios**:

1. **Given** a fixture whose extreme rays are all enumerated, **When** the basis is computed with the sparsity
   aim, **Then** its total number of non-zeros is below the aim-off weight and within 2% of the minimum (SC-002,
   revised at T010).

---

### User Story 3 - Unchanged guarantees and reproducibility (Priority: P1)

Every guarantee the function makes still holds:
- the accuracy target;
- non-negativity;
- the `status` fields and outcome classification;
- left/right symmetry;
- `initialBasis`, `checkpointFile`, restarts and time budgets.

A user who turns the sparsity aim off gets exactly the previous results for a given seed.

**Why this priority**: the function feeds rank determinations (moietyRank). Constitution Principle I requires
backward compatibility.

**Independent Test**: the existing greedy and nullspace tests pass. With the aim off and a fixed seed, `Zpos`
is bit-for-bit the pre-change output on a fixture.

**Acceptance Scenarios**:

1. **Given** the sparsity aim off and a fixed seed, **When** the function runs on a recorded fixture, **Then**
   `Zpos`, `status.raysFound` and `status.nLPSolves` equal the recorded values.
2. **Given** right mode, **When** the aim is on, **Then** every guarantee holds as in left mode.

---

### User Story 4 - See how sparse the basis is (Priority: P2)

Without parsing console text, the user can read from `status` how sparse the returned basis is (total
non-zeros, largest row support), and whether the sparsity aim ran.

**Independent Test**: the new `status` fields are present on every call, including early returns, and match
the returned `Zpos`.

**Acceptance Scenarios**:

1. **Given** any call, **When** it returns, **Then** `status` reports the total number of non-zeros of `Zpos`,
   its largest row support, and whether the sparsity aim ran.

### Edge Cases

- **Structural shortfall** (raw Harvey): the aim cannot create rays that do not exist. The outcome and
  `shortfallKind` MUST be unchanged, and the time to reach them MUST respect the same budgets.
- **Supplied `initialBasis`**: kept supplied vectors are returned unchanged as the leading rows, as now. The aim
  applies only to the rays searched for. A dense supplied basis is not made sparser.
- **Ties** (several independent rays with the same support size): any of them is acceptable. The choice MUST
  be deterministic for a fixed seed.
- **A sparser candidate that misses the accuracy target**: it is rejected as now. Accuracy has priority over
  sparsity.
- **Time budget reached while improving sparsity**: the function returns the complete basis it has, never an
  incomplete one because of the sparsity aim, and `status` says that the aim was cut short.
- **Very large operative matrices**: the aim MUST work on Harvey's size (nVar about 58,000, nullity about
  2,200). Unlike the orthogonal bias, it must not depend on a dense nullspace basis above
  `maxElementsForSpectrum`.
- **Orthogonal bias on as well** (smaller models): both apply. The sparsity aim decides which rays are kept, and
  the bias still helps find independent ones.
- **Paired solver comparison** (`param.compareSolvers`): every solver receives the same objectives.

## Requirements *(mandatory)*

### Functional Requirements

**Sparsity**
- **FR-001**: With the sparsity aim on, the function MUST prefer, among independent extreme rays that meet the
  accuracy target, rays with fewer non-zeros. It MUST do this at every step of the search, so that the
  returned basis approximates the greedy minimum-weight basis.
- **FR-002**: On the enumerable fixtures in the tests (US2), the returned basis MUST be lighter than the basis
  without the aim and within 2% of the minimum total number of non-zeros, counted as `nnz(Zpos)`. The method is
  a heuristic (revised at T010, 2026-11-15).
- **FR-003**: The aim MUST NOT reduce completeness. If the search without the aim returns `'complete'` on an
  input, the search with it MUST return `'complete'` on that input within the same time budget.

**Correctness**
- **FR-004**: Acceptance is unchanged:
  - the same accuracy target and rank test;
  - non-negativity of `Zpos`;
  - every documented `status` field keeps its meaning;
  - left/right symmetry;
  - the semantics of `initialBasis`, `checkpointFile`, restarts, `maxTime` and `maxNewBasisTime`.

**Interface and reproducibility**
- **FR-005**: The aim MUST be controlled by a documented `param` field, with no change to the function's
  signature. The default is ON (clarification 2026-11-15). With the aim off, the function MUST consume the
  random stream and return results exactly as before this feature.
- **FR-006**: `status` MUST report, on every call including early returns:
  - the total number of non-zeros of `Zpos`;
  - its largest row support;
  - whether the sparsity aim ran, and whether it was cut short by a budget.
- **FR-007**: The help text MUST document the aim, its parameter and default, and the new `status` fields. If
  the default changes results, it MUST also carry a CHANGE OF DEFAULT NUMERICAL BEHAVIOUR note in the style of
  the existing ones. Because the default is on, the note is required.

**Verification**
- **FR-008**: The narrowest checks MUST be:
  - an enumerable fixture with a known minimum-weight basis (US2);
  - a fixed-seed, bit-for-bit check with the aim off;
  - the existing greedy and nullspace tests.
- **FR-009**: The Harvey benchmark MUST report completeness, the total and largest-row non-zeros, the worst
  residual, the wall time and the LP solves, with and without the aim. Solver status strings and residual
  scale labels MUST be preserved exactly. Multiple seeds are used where the wall time allows; otherwise the
  number of seeds is recorded with the reason.

### Key Entities

- **Ray weight**: the number of non-zeros of an accepted ray, counted at the tolerance the function already uses
  for support.
- **Basis weight**: the sum of the ray weights of `Zpos`, i.e. `nnz(Zpos)`.
- **Minimum-weight basis**: a basis of the non-negative rays with the smallest basis weight. By the matroid
  greedy property it also has the smallest largest-row support.
- **Prepared Harvey instance**: the consistent, full-row-rank internal matrix from
  `prepareHarveyConsistentModel` (57,974 x 78,375, left nullity 2,215).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: On the prepared Harvey instance, the basis with the sparsity aim is complete (2,215 rays) within
  the 8 h budget. Its `nnz(Zpos)` is recorded against the baseline (112,547 at 2,200 rays, incomplete; T001), with
  no fixed margin (Gate 2, 2026-11-15: the current search does not complete Harvey in 8 h, so there is no complete
  basis to cut against).
- **SC-002**: On every enumerable fixture in the tests, the returned basis weight is below the weight without
  the aim (same seed) and at most 2% above the minimum-weight basis weight. Revised at T010 (2026-11-15, maintainer
  choice "Pool 1, relax SC-002"): no default was both exact on ecoli_core and good on Recon3D
  (`measurements/sparse-defaults.md`).
- **SC-003**: Across all runs, every returned basis meets `status.acceptanceTarget` and is non-negative, and the
  outcome is `'complete'` wherever the search without the aim was `'complete'`.
- **SC-004**: With the aim off and a fixed seed, `Zpos` is bit-for-bit the pre-change output on the fixture.
- **SC-005**: On the prepared Harvey instance, the search with the aim completes within the same 8 h budget the
  baseline was given (`maxTime` 28,800 s). The wall time is recorded (Gate 2: the baseline did not complete, so
  there is no time to double).
- **SC-006**: `testGreedyExtremeRayBasis`, `testGreedyExtremeRayBasisResume`, `testCheckNullspaceBasis` and
  `testNullspaceAccuracyTarget` pass under the default setting, and the fast-mode `testAll` has no test that
  passed before and fails after.
- **SC-007**: On the Recon3D internal matrix (5 seeds), the median wall time with the aim is at most 2 times
  that without it, and the median basis weight is lower.

## Assumptions

- **Harvey instances**: the prepared instance comes from `prepareHarveyConsistentModel` in the variationalKinetics
  repository (`papers/harveyStoichiometricConsistency/`) applied to `Harvey_1_04c.mat`. It is used as a benchmark
  input, not added to this repository. Its internal matrix is cached as a MAT-file under the gitignored
  `results/` tree. The raw 1.04c instance is the structural-shortfall check.
- **Smaller benchmarks**: Recon3D (left nullity 251) and the test models (ecoli_core, iDopaNeuroC), because a
  Harvey run takes hours.
- **Solver**: gurobi through `param.solver`, as now.
- **Sparsity is counted** on the returned `Zpos`, with entries below the function's existing support threshold
  counted as zero. Only the count of non-zeros matters; the magnitudes do not.
- **Default**: the aim is ON by default (clarification 2026-11-15). Callers such as moietyRank therefore get
  sparser bases. With it off, nothing changes.
- **Harvey criteria** (Gate 2): complete within 8 h, weight reported (SC-001, SC-005). The 2x time bound stays
  on Recon3D (SC-007).
- **Scope**: `greedyExtremeRayBasis.m`, its tests and its help text. Callers, `findExtremePool.m`,
  `getNullSpace.m`, `solveCobraLP.m`, the cardinality tools, `external/` and `deprecated/` are not modified.

## Traceability

| Requirement / scenario | Test | Source |
|---|---|---|
| US1, FR-001, FR-003, SC-001, SC-005, SC-007 | Harvey benchmark script + recorded results in this feature directory | greedyExtremeRayBasis.m |
| US2, FR-002, SC-002 | testGreedyExtremeRayBasis (enumerable fixture) | greedyExtremeRayBasis.m |
| US3, FR-004, FR-005, SC-003, SC-004, SC-006 | testGreedyExtremeRayBasis, testGreedyExtremeRayBasisResume, testCheckNullspaceBasis, testNullspaceAccuracyTarget, fast-mode testAll | greedyExtremeRayBasis.m |
| US4, FR-006 | testGreedyExtremeRayBasis | greedyExtremeRayBasis.m |
| FR-007 | help text review | greedyExtremeRayBasis.m |
| FR-009 | Harvey benchmark script | greedyExtremeRayBasis.m |
