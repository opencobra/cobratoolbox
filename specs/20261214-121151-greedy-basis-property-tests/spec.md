# Feature Specification: Property checks, not reference bases, in the greedyExtremeRayBasis tests

**Feature Branch**: `20261214-121151-greedy-basis-property-tests`

**Created**: 2026-12-14

**Status**: Draft

**Input**: User description: "Replace the cross-machine reference-basis comparisons in the
greedyExtremeRayBasis tests with checks of the mathematical properties every valid answer has.
For a stoichiometric matrix N there are many alternative L with L*N = 0, L(i,j) >= 0 and
rank(L) = #rows(L) = #rows(N) - rank(N); likewise for the right nullspace. Which basis the
function returns depends on seed, LP solver and version, vertex choice and BLAS rounding, so a
test must not require it to match a stored reference recorded on another machine."

## Background

`greedyExtremeRayBasis` returns a non-negative basis of the left nullspace (`L`, `k x m`) or the
right nullspace (`R`, `n x k`) of a matrix `N`, built from extreme rays of the cone
{x >= 0 : x'N = 0} (resp. {x >= 0 : N x = 0}). Such a basis is never unique: each ray can be
rescaled by any positive factor (an integer basis by any positive integer), and whenever the cone
has more than `k` extreme rays there are other choices of rays too. All are equally correct. The function chooses among them by solving LPs
with seeded random or targeted objectives, so the basis it returns depends on the random stream,
the LP solver and its version, the vertex the solver lands on when an LP has ties, and the
rounding of the numerical libraries.

Three sections of the tests nevertheless require the returned basis to equal one recorded on
another machine:

| Where | Reference | Comparison today |
|---|---|---|
| `testGreedyExtremeRayBasis.m`, "Orthogonal bias and sparse basis off" (~l. 1041-1070) | `greedyBiasOffBaseline.mat` | bit for bit (`isequal`), plus exact `raysFound`, `nLPSolves` |
| `testGreedyExtremeRayBasis.m`, "Reproduction of earlier releases" (~l. 1281-1345) | `greedyReproductionReference.mat` | up to rounding, plus exact `raysFound`, `nLPSolves`; trace on failure |
| `testGreedyExtremeRayBasisResume.m`, section 1b (~l. 47-108) | `greedyIDopaNeuroCLeftBaseline.mat` | up to rounding, plus exact `raysFound`, `nTargetedObjectives`, `raysRejectedForDependence` |

These comparisons failed on CI (R2024b, gurobi 12) for every merge since #2738. Feature
`20261211-155631-fix-three-ci-tests` (PR opencobra#2739) made them pass by relaxing the
comparison to "up to rounding", by making the function's signs independent of the SVD, and by
re-recording two references. The tests still encode one particular basis: on iDopaNeuroC a
relative change of 1e-15 in one LP objective already gives another, equally valid, ray. The
next solver upgrade, BLAS change or MATLAB release can fail them again without any defect in
the function, and a pass says only that the environment did not change.

Constitution Principle III already states the rule this feature applies: equality asserts are
for integer or discrete values only, and an optimization test MUST verify that the returned
solution satisfies the constraints imposed, not merely that it matches an earlier one.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A valid basis passes on any machine (Priority: P1)

A maintainer runs the greedy tests on CI or on a workstation with a different MATLAB release,
BLAS library or gurobi version. Whatever valid non-negative basis the function returns, the tests
pass; they fail only if the basis is not a valid non-negative basis of the requested nullspace.

**Why this priority**: this is the defect: the tests currently fail for correct output, and
failures that are not defects train people to ignore the suite.

**Independent Test**: run `testGreedyExtremeRayBasis` and `testGreedyExtremeRayBasisResume` by
name, as CI runs them, on R2025a (gurobi 11) and on CI (R2024b, gurobi 12); both pass. Then
substitute a different valid basis (for example, the rows permuted, rescaled by positive factors,
or a basis found with another seed) at each former reference comparison; the checks still pass.

**Acceptance Scenarios**:

1. **Given** the three former reference sections, **When** they run, **Then** each asserts, for
   the basis returned, that it is non-negative, that every row (column) meets the acceptance target
   on its nullspace residual, and that it has full rank with as many rays as the nullity, and
   asserts nothing about which rays were found.
2. **Given** a returned basis whose rays are a permutation, a positive rescaling, or another valid
   choice of extreme rays than any stored file, **When** the checks run on it, **Then** they pass.
3. **Given** the integer outputs of the run, **When** they are checked, **Then** only quantities
   that every valid answer shares are compared exactly (`raysFound` equals the nullity, the outcome
   is `'complete'`, the reported options are as requested); path-dependent counts (LP solves,
   targeted objectives, rays rejected for dependence, restarts) are not compared with a stored value.

---

### User Story 2 - An invalid basis is still caught (Priority: P1)

A maintainer introduces a defect that makes the function return a basis that is not a valid
non-negative nullspace basis. The tests fail and the message says which property failed.

**Why this priority**: removing the reference comparisons must not remove the tests' power to
detect a wrong answer; the property checks replace it.

**Independent Test**: negative controls in the test, built from a basis that passed, each
violate one property and must be rejected, with a message naming the property.

**Acceptance Scenarios**:

1. **Given** a valid basis with one entry made negative beyond the tolerance, **When** checked,
   **Then** the check fails on non-negativity.
2. **Given** a valid basis with one ray perturbed so its residual exceeds the acceptance target,
   **When** checked, **Then** the check fails on accuracy.
3. **Given** a valid basis with one ray replaced by a copy (or positive combination) of another,
   **When** checked, **Then** the check fails on rank.
4. **Given** a valid basis with one ray removed, **When** checked, **Then** the check fails on
   rank (fewer rays than the nullity).
5. **Given** a valid basis from the LUSOL seed or the LP search, with one ray replaced by a
   non-negative, non-extreme vector of the cone that keeps the rank (that ray plus another ray of
   the basis), **When** the extremality check runs (FR-005), **Then** the check fails on extremality.

---

### User Story 3 - Determinism and copied rays are still checked exactly (Priority: P2)

The function promises that, in one session, the same call with the same seed gives the same
basis, and that rays it is given (a seed basis, a checkpoint, a resumed partial basis) come back
unchanged. These are exact promises about the function, not about the machine, and stay exact.

**Why this priority**: the reference comparisons also served, loosely, as determinism checks;
that coverage must not be lost when they go.

**Independent Test**: for each former reference configuration, two identically seeded calls in
the same session return `isequal` bases; the existing `isequal` checks on copied rays
(initialBasis, checkpoint, resume, kept seed rows) are untouched and pass.

**Acceptance Scenarios**:

1. **Given** each former reference configuration, **When** it is run twice in the session with the
   same seed, **Then** the two bases are equal bit for bit and their integer counts are equal.
2. **Given** the existing checks that compare copied rays with `isequal`, **When** the feature is
   implemented, **Then** they are unchanged and still pass.

### Edge Cases

- **Entries of rounding size**: the iDopaNeuroC `Z` held entries down to 9.3e-33, but `Z` is the
  floating-point basis and is not judged. `Zpos` is clipped at zero by the function, and its smallest
  entry is exactly 0 in every configuration measured (research R2), so non-negativity of `Zpos` is
  judged exactly, as `checkNullspaceBasis` does (`all(B(:) >= 0)`).
- **Rank of a large basis**: on iDopaNeuroC (105 x 1244) and larger, rank is decided with the
  rank-revealing method the toolbox already uses for this purpose (LUSOL where available), not a
  dense SVD; the check must run within the test's existing time budget.
- **Nullity 0**: a matrix of full row rank (left) has an empty basis; the checks must accept
  `0 x m` and report `raysFound == 0`.
- **Incomplete run**: if the function returns `outcome ~= 'complete'` (time budget), the test
  fails with that outcome in the message, rather than reporting a rank deficiency.
- **Missing papers submodule**: section 1b keeps its current skip, with the reason printed, when
  `iDopaNeuroC.mat` is absent.
- **No gurobi**: the former reference sections required gurobi only because the reference was
  recorded with it. The property checks hold for any LP solver; whether they now also run with
  other solvers is decided in planning (FR-009).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The three sections listed in the Background MUST NOT compare the returned basis, or
  any path-dependent count, with a value stored from another run.
- **FR-002**: In place of each comparison, the test MUST assert that the returned basis is
  non-negative (exactly: `Zpos` is clipped at zero; see Edge Cases), that every ray meets the function's own acceptance
  target on its nullspace residual, and that the basis has full rank equal to the nullity of the
  operative matrix, for the left mode and, where the section runs it, the right mode.
- **FR-003**: The judgement in FR-002 MUST use the same acceptance target the function certifies
  its output against (as `checkNullspaceBasis` does via `nullspaceAccuracyTarget`), so the test
  and the function cannot drift apart.
- **FR-004**: Integer checks in these sections MUST be limited to quantities every valid answer
  shares: `raysFound` equal to the nullity, the outcome, and the options the status reports.
- **FR-005**: In the sections this feature rewrites (FR-001), the tests MUST check that each ray
  of the returned basis is an extreme ray of the cone (the restriction of the operative matrix to the
  ray's support has nullity 1) when the function documents that its rays are extreme: rays from the LUSOL seed and rays found by the
  randomised LP search (`remainingDirections = 'search'`). Rays from the pooled completion
  (`'pooled'`, the default) and the MILP exchange (`'milp'`), and vectors supplied by the caller
  (`initialBasis`), are not checked for extremality: the function makes no such promise for them.
  Whether it should is out of scope (a separate feature if wanted), as is adding the check to other
  sections of the tests.
- **FR-006**: Each property check MUST have a negative control in the test showing it rejects a
  basis that violates that property alone (User Story 2), and its failure message MUST name the
  property that failed and the configuration.
- **FR-007**: Each former reference configuration MUST keep a same-session determinism check: two
  identically seeded calls return bases equal bit for bit (User Story 3).
- **FR-008**: The existing exact checks on copied rays (initialBasis, checkpoint, resume, kept seed
  rows, the right mode returning the transpose of the left) MUST be left unchanged.
- **FR-009**: The sections MUST declare their solver needs with `prepareTest` and skip gracefully;
  a section MUST NOT fail because the LP solver differs from the one a reference was recorded with.
- **FR-010**: Test-only helpers that exist only to compare with a stored basis
  (`sameBasisUpToRounding`, `assertSameBasisControls`, `basisDifference`, `reproductionTrace`,
  `nonDefaultLPParameters`, `parameterValue`, `assertTraceControls`, and `runEnvironment` where it
  is no longer used) MUST be removed, and the reference files
  `greedyBiasOffBaseline.mat`, `greedyReproductionReference.mat` and
  `greedyIDopaNeuroCLeftBaseline.mat` MUST be deleted once no test loads them. Scripts that
  generated them remain in their (historical) spec folders and are not edited.
- **FR-011**: No file under `src/` changes. In particular `greedyExtremeRayBasis` and
  `checkNullspaceBasis` are used as they are.
- **FR-012**: The header comments of both tests MUST describe what is now checked, and why a
  stored basis is not (alternative optimal bases), replacing the comments that describe the
  references, their provenance and the CI history of those comparisons.
- **FR-014**: Every exact comparison of a basis or ray in the two tests MUST be one of: (a) a ray
  the function was given and must return unchanged (initialBasis, checkpoint, resume, kept seed
  rows); (b) a comparison between two runs in the same session (determinism, inert options,
  right mode as the transpose of left); (c) a ray whose value the test itself fixes by a stubbed
  LP; or (d) a computed ray compared only up to positive scaling, where the test states, in a
  comment, why the cone leaves exactly that ray (for example F4: `S4 = [1;-1;0]` has the two
  extreme rays (1,1,0) and (0,0,1), and (1,1,0) is supplied). Planning MUST list every exact
  comparison with its class; a computed-ray comparison that fits none of (a)-(d) MUST be replaced
  by the property checks of FR-002 and FR-005.
- **FR-013**: The known-defects record (`.github/scripts/known_defects.py --check`) MUST give the
  same result after the change as before it.

### Key Entities

- **Operative matrix `N`**: the matrix whose nullspace is requested (`model.S`, restricted to
  `SConsistentRxnBool` when the function does so), and its nullity `k`.
- **Returned basis**: `Zpos` (and `Z`) from `greedyExtremeRayBasis`, `k x m` (left) or `n x k`
  (right), with its `status` (outcome, `raysFound`, acceptance target).
- **Property verdict**: for one basis, the outcome of non-negativity, accuracy, rank and, for
  rays from the LUSOL seed or the LP search (FR-005), extremality, with the property that failed; `checkNullspaceBasis` returns the first three.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: `testGreedyExtremeRayBasis` and `testGreedyExtremeRayBasisResume` pass by name, as CI
  runs them, locally on R2025a or R2026a and on the CI runner (R2024b, gurobi 12).
- **SC-002**: The tests load no stored basis: no test under `test/` references any of the three
  reference files, and the three files are gone.
- **SC-003**: Every negative control of FR-006 fails its check with a message naming the property:
  5 controls, each run in the test.
- **SC-004**: Replacing the returned basis at each former comparison by a permuted and positively
  rescaled copy of itself leaves every check passing (shown once, in verification).
- **SC-005**: The wall time of each of the two tests does not grow by more than 10% or 5 s, whichever
  is larger, over its time on `develop` at 25990cea6, measured on the same machine. (Amended at
  Gate 3, 2026-12-14: the same-session determinism check of FR-007 adds a second iDopaNeuroC call,
  about 2.7 s, which no 10% limit on a 7 s test can hold.)
- **SC-006**: `git diff --stat` against `develop` shows changes only to the two tests, the deleted
  reference files, this feature's `specs/` folder, and the Spec Kit bookkeeping files `CLAUDE.md`
  (plan pointer) and `.specify/feature.json`.

## Clarifications

### Session 2026-12-14

- Gate 3: SC-005 limit was +10%; the Resume test grew 6.9 s -> 10.5 s for the FR-007 iDopaNeuroC rerun. → A: keep the rerun; SC-005 becomes +10% or +5 s, whichever is larger.

- Q: Does extremality hold in every mode? → A: Check it only where the function documents it: rays from the LUSOL seed and from the randomised LP search; not the pooled completion, the MILP exchange, or supplied vectors (FR-005).
- Input: "Even if the basis is composed of integers, it is not unique." → no exact comparison of a computed basis may rely on uniqueness without stating why the cone leaves that ray, and then only up to positive scaling (FR-014, Assumptions).

## Assumptions

- The validity of the returned basis is what the tests should guarantee; which valid basis is
  returned is not part of the function's contract across environments. Users who need one fixed
  basis store it (for example as `model.L`) rather than recompute it.
- `checkNullspaceBasis` (src/analysis/topology/extremeRays/optimalRays) already decides
  non-negativity, per-row accuracy against the function's acceptance target, and rank equal to the
  nullity, and is itself tested by `testCheckNullspaceBasis`; reusing it is preferred to new checks
  written in the tests. The extremality check of FR-005 does not exist there and would be a
  test-local helper (adding it to `src/` would be a separate feature, per FR-011).
- A non-negative nullspace basis is never unique, even when its entries are integers: every ray
  can be rescaled by any positive factor (an integer basis by any positive integer), and whenever
  the cone has more extreme rays than the nullity there are other choices of rays as well. Being
  small or integer-valued therefore never makes a computed basis "the" answer (FR-014).
- `greedyRecon3TfullRankFR.mat` and `greedySparseFixture.mat` hold input matrices, not reference
  bases, and stay.
- The comparisons with the output of earlier releases (`1cf14bd32`, `980e532b2`) were added to
  show that new options are inert when absent. That promise is kept by FR-007 within a session and
  by the property checks; it is no longer asserted against an earlier release's output.

## Traceability

| Acceptance criterion | Discharging test | src/<domain>/ function under test |
|----------------------|------------------|-----------------------------------|
| US1-1, US1-2, FR-001, FR-002, FR-003 | `testGreedyExtremeRayBasis` (bias-off and reproduction sections), `testGreedyExtremeRayBasisResume` (section 1b) under `test/verifiedTests/analysis/testTopology/` | `src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis` (judged by `checkNullspaceBasis`) |
| US1-3, FR-004 | same sections | `greedyExtremeRayBasis` (`status`) |
| US2-1 to US2-4, FR-006 | negative controls in `testGreedyExtremeRayBasis` | `checkNullspaceBasis` |
| US2-5, FR-005 | extremality check and its negative control in `testGreedyExtremeRayBasis` | `greedyExtremeRayBasis` |
| US3-1, FR-007 | determinism checks in both tests | `greedyExtremeRayBasis` |
| US3-2, FR-008 | existing copied-ray checks in both tests (unchanged) | `greedyExtremeRayBasis` |
| FR-009 | `prepareTest` declarations of both tests | — (test harness) |
| FR-010, SC-002 | `git grep` of the three file names under `test/` returns nothing | — (no source function) |
| FR-011, SC-006 | `git diff --stat develop` | — (no source function) |
| FR-012 | header comments of both tests | — (no source function) |
| FR-014 | classification table in `plan.md`; comments at each class-(d) comparison | `greedyExtremeRayBasis` |
| FR-013 | `python3 .github/scripts/known_defects.py --check` | — (no source function) |
| SC-001 | both tests run by name locally and on CI | `greedyExtremeRayBasis` |
| SC-004 | verification record of this feature | `checkNullspaceBasis` |
| SC-005 | timing record of this feature | — (no source function) |
