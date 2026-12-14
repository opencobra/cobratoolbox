# Feature Specification: Fix the three tests still failing after #2738

**Feature Branch**: `20261211-155631-fix-three-ci-tests` (from `upstream/develop` at `e431755b2`)

**Created**: 2026-12-11

**Status**: Draft (US1-US3 implemented in `3f6e70549`; US4 added 2026-12-12)

**Input**: User description (maintainer, 2026-12-11): "Could you fix these three failed tests?".
These are the three failures of the CI report of #2738 that #2739 does not fix.

## Background

The CI report of #2738 lists 41 failures. #2739 restores the code the merge dropped and fixes 38 of
them. The other three were run on the maintainer's machine (MATLAB R2025a, gurobi 11.0.3) and
diagnosed:

| Test | CI message | Cause |
|---|---|---|
| `testCheckThermodynamicConsistency` | "Incorrect size(model.sense)" | The CI runner runs each test by file name. A stale 14-line script with the same name, `src/analysis/thermo/thermoFBA/testCheckThermodynamicConsistency.m` (2025), comes first on the MATLAB path, because `initCobraToolbox` re-adds `src/analysis/thermo/**` after `test/`. That script builds a model without `sense` and calls the quarantined `checkThermodynamicConsistency`, which stops. The real test, added on 2026-11-25, never runs in CI. |
| `testGreedyExtremeRayBasis` | "ecoli, P: the reproduction settings must give the release's output bit for bit." | The test compares a floating-point basis with a stored reference using exact equality. The reference was recorded on MATLAB R2026a with gurobi 13.0.3. On another machine the basis has the same size, rays, row order, supports and LP count; only rounding differs (largest difference 4.2e-17). |
| `testGreedyExtremeRayBasisResume` | "absent options do not reproduce the basis of the code before them (iDopaNeuroC)" | The same: same size, rays, row order and supports, the largest difference 1.4e-15. |

The greedy tests and their references arrived in opencobra with #2738, from the fork side
(`d9f80f07d`, 2026-11-16). The hand resolution of that merge did not touch them.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The thermodynamic test that CI runs is the real one (Priority: P1)

A maintainer reads the CI report. The entry for `testCheckThermodynamicConsistency` must report
the test in `test/verifiedTests/analysis/testThermo/`, not a stale script of the same name.

**Why this priority**: it has failed every CI run since 2026-11-25, and it hides the real test.

**Independent Test**: after `initCobraToolbox`, the name resolves to the test under
`test/verifiedTests/`, and running the test by name, as CI does, passes.

**Acceptance Scenarios**:

1. **Given** an initialised toolbox, **When** the test is run by name, as the CI runner runs it,
   **Then** the file under `test/verifiedTests/analysis/testThermo/` runs, and it passes.
2. **Given** a user script that runs the old scratch script by name, **When** it runs after the
   change, **Then** the old script is still available in `deprecated/`, unchanged, with lower
   priority on the path than the test (deprecation, not deletion).

---

### User Story 2 - The greedy reproduction checks pass wherever the basis is the same (Priority: P2)

A maintainer runs the greedy tests on a machine other than the one that recorded the references.
When the function returns the same basis up to rounding, the checks pass. When it returns a
different basis (another vertex, other rays, another search path), they fail, as now.

**Why this priority**: two failing tests on every machine except the one that recorded the
references, including the CI runner.

**Independent Test**: `testGreedyExtremeRayBasis` and `testGreedyExtremeRayBasisResume` pass on the
maintainer's machine, by name, as CI runs them.

**Acceptance Scenarios**:

1. **Given** a basis equal to the reference up to rounding (the same size, the same support, and
   every entry within the stated tolerance), **When** the reproduction checks run, **Then** they
   pass.
2. **Given** a basis whose support, size or any entry beyond the tolerance differs from the
   reference, **When** the checks run, **Then** they fail with the existing message.
3. **Given** the integer counts of the search (rays found, LP solves, restarts, targeted
   objectives, rays rejected for dependence), **When** the checks run, **Then** they are still
   compared exactly.

---

### User Story 3 - The record of #2739 is correct (Priority: P3)

A reviewer of #2739 reads that the merge "brought nothing into this function or its tests". That
is wrong: the greedy tests arrived with #2738. The reviewer gets corrected text and a pointer to
this fix.

**Why this priority**: documentation only, but a reviewer may act on the wrong cause.

**Independent Test**: the corrected text names the cause of each of the three failures and this
pull request.

**Acceptance Scenarios**:

1. **Given** the description of #2739, **When** the maintainer replaces its "Not fixed here"
   section with the corrected text, **Then** it states the causes found here.

---

### User Story 4 - A greedy reproduction failure says what differs (Priority: P2)

*Added on 2026-12-12, after CI ran #2739 at `3f6e70549`.* The thermodynamic test passed there, but
both greedy comparisons still failed, with the same messages (1234 passed, 2 failed). The CI image
runs gurobi 12; the references come from gurobi 13.0.3, and the maintainer's machine (gurobi
11.0.3) matches them up to rounding. The messages do not say what differs, and the CI log holds
only the message, so the cause on CI is unknown. The maintainer chose (2026-12-12, "go with option
1") to make the failure messages say what differs, before deciding the fix.

**Why this priority**: the two remaining CI failures cannot be fixed without knowing whether CI
finds another vertex or only a larger numerical difference.

**Independent Test**: both greedy tests still pass by name on the maintainer's machine; a basis
altered in size, support or value gives a message that names that difference.

**Acceptance Scenarios**:

1. **Given** a run whose basis differs from the reference, **When** the reproduction check fails,
   **Then** the message keeps its first sentence and adds: the sizes of the basis and the
   reference; when the sizes are equal, the number of entries in the support of only one, the
   number of rows with a difference beyond the tolerance, the largest difference and the
   tolerance; the integer counts and their reference values; the MATLAB release, the gurobi
   version and the LP feasibility and optimality tolerances in effect.
2. **Given** a run that matches the reference up to rounding, **When** the check runs, **Then** it
   passes, as before.

### User Story 5 - A failed fixture reproduction traces the LP that diverged (Priority: P2)

*Added on 2026-12-12, after CI ran #2739 at `83a6d14cb`.* With US4's messages, CI (MATLAB R2024b,
gurobi 12.0, LP feasTol and optTol 1e-6) reports:

- the sparse fixture, configuration P: same size and counts as the reference (11 rays, 11 LP
  solves), but 149 entries in the support of only one, 6 rows different, largest difference 0.333:
  other rays, not rounding;
- iDopaNeuroC: `Z` identical, `Zpos` with 4 rows different, every count equal.

On the maintainer's machine (R2025a, gurobi 11.0.3), the iDopaNeuroC difference is reproduced in
kind by a relative change of 1e-15 in the LP objectives (research R5). The fixture result does not
move under any change available there: every gurobi method, one thread, objective changes up to
1e-10, a rotation of the orthogonal-bias basis, five MKL code paths. No file of the path shadows a
function the search calls. What is left is gurobi 12, MATLAB R2024b, or state left by an earlier
test of the CI session, which this machine cannot separate. The maintainer chose (2026-12-12, "go
with the diagnostic commit to #2739") to have the next CI run report which LP first returns a
different ray.

**Why this priority**: the fixture failure cannot be fixed, or the reference re-scoped, without
knowing which of the three causes applies.

**Independent Test**: the greedy test passes by name on the maintainer's machine, and the trace of a
reference altered in one ray names that ray, its LP and the objective digest of that LP.

**Acceptance Scenarios**:

1. **Given** a fixture reproduction that fails, **When** the message is built, **Then** it adds a
   trace from a rerun of the same call, with the same seed, through the function's paired-comparison
   record (one row per LP solved): the first ray that differs from the reference; for each LP solved
   while that ray was searched for, its gurobi status, residual, number of entries at a bound,
   whether it met the accuracy target and was independent, and its objective digest; the objective
   digest of the first LP; the differing ray of the failing run, as index:value pairs; whether the
   rerun returns the failing basis exactly; and the LP parameters whose value differs from their
   default.
2. **Given** a fixture reproduction that passes, **When** the check runs, **Then** no rerun is made,
   and the check passes as before.

### User Story 6 - The greedy search does not depend on the sign a factorisation returns (Priority: P1)

*Added on 2026-12-13, after CI ran #2739 at `564c32156`.* The US5 trace reports: the first LP
objective equal to the maintainer's machine, rays 1 to 4 equal, another objective at LP 5, gurobi
OPTIMAL, the rerun identical, no LP parameter changed. The cause is in `greedyExtremeRayBasis`
(research R6):

- the orthogonal bias draws its direction as `Q*r`, with `Q = orth(full(Z'))`. `orth` takes `Q` from
  an SVD, which fixes each column only up to its sign. With columns 8 and 11 of `Q` negated, the
  maintainer's machine reproduces the CI failure exactly (149 support entries, 6 rows, largest
  difference 0.333, first ray 5, the same ray 5), and the CI objective of LP 5 within 3e-17;
- the targeted objective takes the leading singular vector "exactly as the SVD returns it", with the
  same arbitrary sign. The iDopaNeuroC comparison runs with the bias off and uses 7 targeted
  objectives; whether this sign explains its CI failure is not confirmed.

The maintainer chose (2026-12-13, "ok, go on fix it and push it") to fix the function.

**Why this priority**: the same call, seed and solver give other rays on another MATLAB release.

**Independent Test**: the three greedy tests pass by name on the maintainer's machine, and CI
(another MATLAB release) passes the fixture reproduction.

**Acceptance Scenarios**:

1. **Given** the bias basis, **When** it is built, **Then** it is the Q factor of a QR factorisation
   of the nullspace basis with the diagonal of R made positive, which is unique for a basis of full
   rank, so it does not depend on a sign choice of the library.
2. **Given** a targeted objective, **When** its direction is taken from the SVD, **Then** it is
   oriented so that its entry of largest magnitude (lowest index among entries within 1e-8 of the
   largest) is positive, by default and not only under the test hook.
3. **Given** the fix, **When** the stored references that depend on these signs are compared,
   **Then** they are regenerated with the fixed function where the result changed, and the tests say
   that these references are of the fixed function.

### Edge Cases

- The scratch script moved to `deprecated/` keeps its name. `deprecated/` sits below `test/` on the
  path, so the test still wins; this is checked after `initCobraToolbox`, as for the two existing
  duplicates in `deprecated/`.
- The rounding differences come from the MATLAB release, the BLAS or the solver version. The
  tolerance must cover them with a wide margin and stay far below any difference a different
  vertex would make.
- A machine without gurobi skips the greedy reproduction sections already. That stays.
- A machine without the `papers` submodule skips the iDopaNeuroC comparison already. That stays.
- Same-session comparisons in these tests (for example a checkpoint against the returned basis)
  are deterministic on one machine. They keep exact equality.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: After `initCobraToolbox`, the name `testCheckThermodynamicConsistency` MUST resolve
  to the file under `test/verifiedTests/analysis/testThermo/`.
- **FR-002**: The stale script MUST be kept, unchanged, under `deprecated/` (Principle II), not
  deleted.
- **FR-003**: In `testGreedyExtremeRayBasis`, the bit-for-bit reproduction check MUST compare the
  basis with the reference by: equal size, equal support (the entries larger than the tolerance in
  magnitude), and every entry within a stated and justified tolerance (Principle III). Entries
  below the tolerance are rounding noise: the iDopaNeuroC reference `Z` holds 954 of them, down to
  9.3e-33.
- **FR-004**: In `testGreedyExtremeRayBasisResume`, the check of the iDopaNeuroC basis against the
  code before the options MUST compare both returned bases in the same way.
- **FR-005**: The integer outputs compared in those sections (rays found, LP solves, restarts,
  targeted objectives, rays rejected for dependence) MUST still be compared exactly.
- **FR-006**: The failure messages MUST stay as they are, and the comments that say "bit for bit"
  MUST say what is now compared, and why.
- **FR-007**: No toolbox function changes. The only source-tree change is the move of the stale
  script.
- **FR-008**: The corrected text for the "Not fixed here" section of #2739 MUST be given to the
  maintainer.
- **FR-009** (US4): When a greedy reproduction check fails, the message MUST keep its first
  sentence and then report what differs, as in US4 scenario 1. The gurobi version is reported as
  `unknown` when the toolbox cannot determine it. This supersedes FR-006 for these two messages
  only: the first sentence stays, the details are appended.
- **FR-010** (US4): What the checks accept MUST NOT change: the same helper, the same tolerance,
  the same exact counts.
- **FR-011** (US4): The description of the difference MUST be checked by the negative controls:
  each altered copy of the reference gives a description that names its difference.

- **FR-012** (US5): When the fixture reproduction fails, the message MUST keep the text of FR-009 and
  append the trace of US5 scenario 1. The rerun MUST use the same model, options and seed as the
  failing call, plus `compareSolvers = {'gurobi'}`, which records each LP without changing the
  search.
- **FR-013** (US5): What the check accepts MUST NOT change (FR-010). The rerun is made only when the
  check fails.
- **FR-014** (US5): The trace MUST be checked by negative controls that run it: against a reference
  altered in one ray, it names that ray and its LP and says the rerun reproduces the run; against a
  reference with one ray fewer and a run altered in one entry, it names the ray after the last one
  of the reference and says the rerun does not reproduce the run; with one LP parameter changed from
  its default, the parameter is listed, and the parameter is restored afterwards.
- **FR-015** (US5): The iDopaNeuroC comparison is not changed by US5. Its finding (research R5) is
  recorded for the maintainer's decision.
- **FR-016** (US6): The orthogonal-bias basis MUST be unique given the nullspace basis: no sign or
  rotation left to the numerical library.
- **FR-017** (US6): The targeted direction MUST be oriented by a rule on its entries, by default.
- **FR-018** (US6): `orthogonalBias = false` MUST still reproduce the objectives of earlier releases
  wherever no targeted objective is used. Results with the bias on, or with targeted objectives, may
  change once; references that change MUST be regenerated and the change stated in the PR.
- **FR-019** (US6): The sign cannot be negated inside the library from a test, so the evidence that
  the old code fails is the CI run at `564c32156` and its exact reproduction here with two columns
  negated (research R6, recorded in `verification/`). The lasting check is the fixture reproduction
  against the regenerated reference, which runs on two MATLAB releases (CI and the maintainer's).
  Scope: the bias basis is unique given `Z`. `Z` comes from LUSOL where it is available (CI and the
  maintainer's machine); without LUSOL it comes from `null`, an SVD, and stays library-dependent.

### Key Entities

- **Reference basis**: a stored matrix of rays from an earlier version of the function, with its
  integer search counts, used to show that the options, when absent, reproduce that version.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: The three tests fail before the change and pass after it, when run by name as CI
  runs them, on the maintainer's machine.
- **SC-002**: After `initCobraToolbox`, the test name resolves to `test/verifiedTests/` first.
- **SC-003**: The tolerance is at least 100 times the largest rounding difference observed
  (1.4e-15), and at least 1000 times smaller than the smallest non-zero entry of the reference ray
  bases (1.68e-5).
- **SC-004**: A basis changed by more than the tolerance in one entry, or with one entry's zero
  support changed, fails the new checks (shown by a check on a perturbed copy, in the
  verification).
- **SC-005**: The diff touches only the two greedy tests and the moved script, apart from this
  feature's directory.
- **SC-006** (US4): On the maintainer's machine, both greedy tests pass by name after the change,
  and the descriptions of the altered copies are recorded in the verification.
- **SC-007** (US4): The next CI run of #2739 reports, for each failing comparison, what differs.
  This is observed after the push; it is not a condition of the commit.
- **SC-008** (US5): On the maintainer's machine, the greedy test passes by name after the change; the
  traced rerun returns the plain run's basis exactly for P and D; the traces of the controls are
  recorded in the verification.
- **SC-009** (US5): The next CI run of #2739 names the first LP whose ray differs, and whether its
  objective digest equals the one recorded on the maintainer's machine. Observed after the push; not
  a condition of the commit.
- **SC-010** (US6): The three greedy tests pass by name on the maintainer's machine, and the next CI
  run of #2739 passes the fixture reproduction.

## Assumptions

- The CI runner keeps running tests by file name (`runScriptFile([file ext])` in
  `test/runTestSuite_Actions.m`). Changing the runner is out of scope.
- Rounding differences of this size come from the environment and are not a behaviour change of
  the function: the size, zero pattern, row order and integer counts are identical.
- The other duplicated test names (`testBilinearDecomposition`, and two in `deprecated/`) resolve
  to the real test, checked with `which -all`, and are out of scope.
- The tests are the maintainer's colleague's; the pull request explains the change of comparison,
  so its author can object.

## Traceability

- US1 → FR-001, FR-002, FR-007; SC-001, SC-002, SC-005.
- US2 → FR-003 to FR-006; SC-001, SC-003, SC-004, SC-005.
- US3 → FR-008.
- US4 → FR-009 to FR-011; SC-006, SC-007.
- US5 → FR-012 to FR-015; SC-008, SC-009.
- US6 → FR-016 to FR-019; SC-010.
