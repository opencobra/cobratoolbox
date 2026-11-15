# Feature Specification: Run testAll under RunMat with optSolver-gurobi and optSolver-mosek

**Feature Branch**: `20261115-173718-runmat-testall-optsolver`

**Created**: 2026-11-15

**Status**: Draft

**Input**: User description: "Give test/testAll.m a non-default option to run under RunMat
(/home/rfleming/drive/sbgCloud/code/runmat) instead of MATLAB. Provide a replacement for the MATLAB startup.m so
RunMat has the right environment. solveCobraLP, solveCobraQP, solveCobraMILP and solveCobraCLP must be able to
call the Rust gurobi/mosek interface in /home/rfleming/drive/sbgCloud/code/optSolver instead of the MATLAB mex
interfaces, as solver options named optSolver-gurobi and optSolver-mosek, as appropriate. Provide a reusable
harness that runs testAll under RunMat, independent of MATLAB. MATLAB builtins not implemented, or not implemented
properly, in RunMat are used to generate revised or new specs in the
/home/rfleming/drive/sbgCloud/code/matlab-interface-spec repo. Revisions to optSolver are made as new features in
the /home/rfleming/drive/sbgCloud/code/optSolver repo."

## Background

- **RunMat** is an independent MATLAB-language runtime (`../runmat`). Earlier features here made COBRA source
  acceptable to it (`20261102-153951-runmat-compat`), added an opt-in `'runmat'` mode to `initCobraToolbox` and
  `testAll` with a compatibility-debt register (`20261104-001324-runmat-init-mode`, constitution VIII-Runtime),
  and an exploration inbox (`specs/20261104-134231-runmat-init-exploration/findings.md`, 28 rows, not yet
  committed) records what still blocks initialisation and `testAll` under RunMat.
- RunMat cannot load MATLAB's MEX solver interfaces for Gurobi and MOSEK, so under RunMat no commercial solver is
  available to the toolbox. RunMat does provide shared-library interoperability (load a native library and call
  its functions).
- **optSolver** (`../optSolver`) is a Rust library that solves matrix-form problems through native Gurobi and
  MOSEK interfaces, with one solver-independent problem, options and result format and independent verification of
  each solution. Today: LP through Gurobi; LP, QP and conic problems through MOSEK; Gurobi QP and second-order cone
  (feature 003). It has no integer (MILP) backend and no interface callable from a MATLAB-language program.
- **matlab-interface-spec** (`../matlab-interface-spec`) is a clean-room repository that specifies the observable
  behaviour of MATLAB builtins from black-box observation, with provenance. RunMat implements builtins from it.
- The maintainer's MATLAB environment is set by a personal `startup.m` (solver environment variables and paths,
  toolbox initialisation, solver selection). Nothing equivalent exists for RunMat.

## Clarifications

### Session 2026-11-15

- Q: Should `optSolver-gurobi` and `optSolver-mosek` also work when the toolbox runs in MATLAB? → A: Yes, in MATLAB
  and RunMat, through one code path with no runtime detection; they are checked in MATLAB against the vendor
  MATLAB interfaces.
- Q: optSolver has no integer backend; what about `solveCobraMILP`? → A: Defer MILP. This feature delivers LP, QP
  and conic (CLP) only; MILP through optSolver is a follow-up.
- Q: What counts as success for the RunMat `testAll` run? → A: The harness completes, every test has a status, and
  every failure is classified and routed. There is no pass-count target.
- Q: How is the work in optSolver and `matlab-interface-spec` run? → A: This feature writes the requests only;
  the maintainer starts them in those repositories.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Run the whole test suite under RunMat with one command (Priority: P1)

A maintainer runs one command that starts RunMat, sets up the same environment the MATLAB start-up provides,
initialises the toolbox, runs `testAll`, and leaves a per-test result file. MATLAB is not started, installed or
licensed for this run.

**Why this priority**: it is the point of the feature: a repeatable measurement of how much of the toolbox works
under RunMat.

**Independent Test**: on a machine with RunMat built, run the harness command with MATLAB absent from the search
path and environment; it completes and writes a result file with one status per test.

**Acceptance Scenarios**:

1. **Given** RunMat is built and the harness configuration names it, **When** the maintainer runs the harness,
   **Then** `testAll` runs under RunMat and a result file lists every test with one of: passed, failed, skipped,
   or not runnable (with the reason).
2. **Given** a test stops RunMat (an error the runtime does not recover from, a crash or a time-out), **When** the
   harness runs, **Then** that test is recorded as failed or not runnable with the reason, and the remaining tests
   still run.
3. **Given** the same commit, RunMat binary and configuration, **When** the harness runs twice, **Then** the
   per-test statuses are the same.
4. **Given** the harness has run, **When** the maintainer compares its result file with a MATLAB fast-mode
   `testAll` result for the same commit, **Then** a comparison lists the tests whose status differs between the
   runtimes.

---

### User Story 2 - Solve LP, QP and conic problems through optSolver (Priority: P1)

A user selects `optSolver-gurobi` or `optSolver-mosek` with `changeCobraSolver`, in MATLAB or under RunMat, and
`solveCobraLP`, `solveCobraQP` and `solveCobraCLP` solve through optSolver instead of the vendor's MATLAB
interface, returning the toolbox's usual solution structure.

**Why this priority**: without a working solver almost every constraint-based test is skipped or fails under
RunMat, so the suite measures little.

**Independent Test**: select each new solver for each problem type it supports and solve a small problem with a
known optimum; compare objective, primal and dual values and status with the vendor's MATLAB interface in MATLAB.

**Acceptance Scenarios**:

1. **Given** `changeCobraSolver('optSolver-gurobi', 'LP')` succeeds, **When** `solveCobraLP` solves a feasible
   LP, **Then** `.stat = 1`, `.origStat` holds optSolver's status, and the objective, primal and dual values agree
   with `gurobi` through its MATLAB interface within the toolbox's feasibility tolerance (`feasTol`).
2. **Given** a problem type that a backend does not support (MILP for either solver in this feature, or QP for
   a backend without it),
   **When** the user selects that solver for that type, **Then** `changeCobraSolver` reports it unavailable for
   that type, as for any solver that lacks a problem type.
3. **Given** an infeasible or unbounded problem, **When** it is solved through either new solver, **Then** `.stat`
   follows the toolbox's canonical meaning (0 infeasible, 2 unbounded, -1 other) and `.origStat` keeps optSolver's
   own status.
4. **Given** the new solvers are installed, **When** a user does not select them, **Then** solver choice, defaults
   and every result in MATLAB are unchanged.

---

### User Story 3 - A RunMat start-up that replaces the MATLAB startup.m (Priority: P1)

The maintainer has a RunMat start-up, kept with the toolbox, that sets what the personal MATLAB `startup.m` sets
for testing: solver library locations and licences, toolbox and model paths, toolbox initialisation in the RunMat
mode, and the default solver choice (the optSolver solvers). Machine-specific values come from a local
configuration, not from the shared files.

**Why this priority**: the harness and the solvers cannot run without it.

**Independent Test**: on a fresh shell with only the documented local configuration, run the RunMat start-up and
query the toolbox state: the toolbox is initialised and the selected LP, QP and CLP solvers are the
optSolver ones where available (MILP keeps the existing selection).

**Acceptance Scenarios**:

1. **Given** a local configuration with the solver library and licence locations, **When** the RunMat start-up
   runs, **Then** the toolbox is initialised and `optSolver-gurobi`/`optSolver-mosek` are selected for the problem
   types they support.
2. **Given** a configuration value is missing or wrong (for example the Gurobi library cannot be found), **When**
   the start-up runs, **Then** it names the missing value and continues with the solvers that are available,
   rather than failing silently.
3. **Given** the shared start-up files, **When** they are read, **Then** they contain no machine-specific paths,
   licence contents or personal directories.

---

### User Story 4 - Turn RunMat gaps into specifications and optSolver gaps into features (Priority: P2)

Each failure under RunMat that is caused by a MATLAB builtin RunMat lacks or implements wrongly becomes a new or
revised specification in `matlab-interface-spec`, through that repository's own process. Each change optSolver
needs (for example an integer backend or an interface callable from RunMat) becomes a feature in the optSolver
repository, through its own process.

**Why this priority**: it is how the gaps get closed, but the harness and solvers deliver value first.

**Independent Test**: for a recorded RunMat failure attributed to a builtin, a specification request exists that
references it; for each optSolver capability this feature relies on, a feature request exists and its state is
recorded.

**Acceptance Scenarios**:

1. **Given** a harness run, **When** a test fails because of a RunMat builtin, **Then** the failure is recorded
   with the builtin's name, the call that fails and the observed behaviour, and it is classified as a missing
   builtin, a wrong builtin, a COBRA defect or an unclassified failure.
2. **Given** a failure classified as a missing or wrong builtin, **When** it is processed, **Then** a request for a
   new or revised `matlab-interface-spec` specification is written, ready for that repository's process, and the
   failure record points to it.
3. **Given** a capability this feature needs from optSolver, **When** it is missing, **Then** an optSolver feature
   request is written, and this feature records the dependency and its state.

---

### Edge Cases

- RunMat is not built, or the configured binary does not start (for example a missing shared library): the
  harness stops before running any test and says why.
- A test hangs under RunMat: a per-test time limit records it as not runnable (time-out) and the run continues.
- A test needs a solver type that no available solver provides under RunMat: it is skipped as `testAll` already
  does for missing solvers, and the result file says which solver was missing.
- The optSolver library is not built or cannot be found, in MATLAB or RunMat: both new solvers are unavailable,
  with the reason, and every other solver is unaffected.
- A solver licence is absent or expired: the solver is unavailable and the reason is shown; it is never reported as
  working.
- optSolver returns a solution that fails its own verification: the toolbox does not report `.stat = 1`.
- Problem sizes from the larger tests (genome-scale models): the new solvers accept the same sparse problem data
  as the MEX interfaces, without densifying it.
- The same failing builtin causes many test failures: it produces one specification request, which lists every
  affected test.
- A failure is caused by COBRA code, not RunMat: it is recorded as a COBRA defect, not as a specification request.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: `testAll` MUST offer a RunMat option that is off by default. With it off, `testAll` in MATLAB MUST
  behave exactly as before (constitution II and VIII-Runtime).
- **FR-002**: A harness MUST run `testAll` under RunMat with one command, without starting MATLAB, and write a
  machine-readable result file with one status per test and a reason for every status other than passed:
  **passed**; **failed** (the test ran and an assertion or error failed it); **skipped** (the test itself declared a
  missing requirement, such as a solver, as `testAll` does today); **not runnable** (the harness could not start or
  finish it: crash, time-out, start-up failure).
- **FR-003**: The harness MUST isolate tests so that one test's crash, hang or unrecoverable error does not stop
  the rest, with a per-test time limit, default 1,800 s, configurable and recorded in the result file.
- **FR-004**: The harness MUST record the commit, the RunMat binary and its version, the solvers available and the
  configuration used, so that a run can be reproduced. It MUST NOT record licence file contents or keys.
- **FR-005**: The harness MUST compare a RunMat result file with a MATLAB fast-mode `testAll` result for the same
  commit and list tests whose status differs, and separately the tests present in only one of the two results.
- **FR-006**: A RunMat start-up MUST set the environment the toolbox tests need (solver library locations and
  licences, toolbox and model paths, initialisation in the RunMat mode, solver selection), taking machine-specific
  values from a local configuration that is not committed. A documented template of that configuration MUST be
  provided.
- **FR-007**: New solver names `optSolver-gurobi` and `optSolver-mosek` MUST be accepted by `changeCobraSolver`
  for the problem types each backend supports among LP, QP and CLP, and MUST be solved by `solveCobraLP`,
  `solveCobraQP` and `solveCobraCLP` through optSolver. They MUST work in both MATLAB and RunMat through the same
  code path, with no runtime detection. MILP through optSolver is out of scope (clarified); for MILP,
  `changeCobraSolver` MUST report both new solvers unavailable; selecting either for `'all'` MUST set the types it
  supports and leave the MILP selection unchanged.
- **FR-008**: Results from the new solvers MUST use the toolbox's solution structure, map optSolver statuses onto
  the canonical `.stat` and keep the native status in `.origStat` and `.origStatText` (constitution IV): optimal
  and verified → 1; feasible but only near-optimal → 3; infeasible → 0; unbounded → 2; anything else, including a
  time limit, a numerical failure or a solution that fails optSolver's verification → -1.
- **FR-009**: The new solvers MUST accept the same problem data (sparse constraint matrices, bounds, senses,
  objective, quadratic term, conic data) as the existing interfaces, without densifying it, and MUST
  pass the solver parameters the toolbox passes today (feasibility and optimality tolerances, time limit, print
  level) where optSolver supports them; unsupported parameters MUST be reported, not silently dropped.
- **FR-010**: Selecting the new solvers MUST NOT change any default; existing solver names and their results MUST
  be unchanged.
- **FR-011**: Every RunMat failure seen by the harness MUST be recorded with the test, the failing call and the
  observed behaviour, and classified (missing builtin, wrong builtin, COBRA defect, unclassified). The record MUST
  extend the existing findings inbox or its successor, not a competing list.
- **FR-012**: Each missing or wrong builtin (one per builtin, listing every affected test) MUST be written up as a
  request for a new or revised specification in `matlab-interface-spec`, ready for that repository's own process
  and constitution (clean room, provenance, human review). The request records RunMat's observed behaviour only.
  This feature writes requests; it MUST NOT edit the RunMat, optSolver or `matlab-interface-spec` repositories
  (clarified). Requests are kept in this feature's `requests/` folder, neither repository having an inbox.
- **FR-013**: Each optSolver capability this feature needs and lacks MUST be written up as a feature request for
  the optSolver repository, and recorded as a dependency with its state (requested, in progress, delivered).
- **FR-014**: Any COBRA code path that exists only because RunMat diverges from MATLAB MUST follow constitution
  VIII-Runtime (opt-in, marker, register, reproducer, re-check).
- **FR-015**: The new solver interfaces MUST have tests that pass in MATLAB, comparing them with the vendor MATLAB
  interfaces on problems with known solutions, for every supported problem type.

### Key Entities

- **Harness run**: one execution of `testAll` under RunMat; holds the commit, binary, configuration, solver list,
  start and end time, and the per-test results.
- **Per-test result**: test name, status, reason, time taken, and the failure record if any.
- **Failure record**: test, failing call, observed behaviour, classification, and a link to the specification
  request or COBRA fix that addresses it.
- **Local configuration**: machine-specific values for the RunMat start-up (RunMat binary, solver library and
  licence locations, model paths); not committed.
- **Cross-repository dependency**: an optSolver feature or a `matlab-interface-spec` specification this feature
  relies on, with its state.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: One command runs the whole `testAll` under RunMat to the end, on a machine without MATLAB on the
  search path, and produces a per-test result for 100% of the tests `testAll` selects.
- **SC-002**: Two runs on the same commit, binary and configuration give identical per-test statuses.
- **SC-003**: For every problem type each new solver supports, a set of small problems with known optima gives the
  same status and objective as the vendor MATLAB interface, and primal and dual values within the toolbox's
  feasibility tolerance (`feasTol`), in MATLAB.
- **SC-004**: With the RunMat option off, the MATLAB fast-mode `testAll` gives the same per-test statuses as on
  develop before this feature.
- **SC-005**: Under RunMat, the number of tests that pass with the optSolver solvers selected is reported against
  the same run with no commercial solver available; the difference is recorded.
- **SC-006**: 100% of the RunMat failures in a harness run are classified, and every failure classified as a missing
  or wrong builtin links to a written specification request. No pass-count target applies (clarified).
- **SC-007**: Every optSolver capability the feature relies on is recorded as a dependency with its delivery state.

## Assumptions

- RunMat is built from `../runmat` by the maintainer; this feature records which commit and binary it used and
  does not build or change RunMat. The binary's own library needs (for example HDF5) are met by the local
  configuration for the harness process only.
- The clean-room rules of `matlab-interface-spec` and of the earlier RunMat work apply: no MATLAB output or
  documentation is sent to the RunMat repository; specifications are written only in `matlab-interface-spec`,
  under its constitution.
- Work in optSolver and `matlab-interface-spec` is started by the maintainer in those repositories, through their
  own Spec Kit processes and human gates; this feature writes the requests and tracks their state, and its own
  changes stay in this repository.
- The new solvers depend on optSolver being callable from MATLAB-language code; until that optSolver feature is
  delivered, US2 and the solver part of US3 cannot be verified.
- `test/testAll.m` already has an opt-in RunMat path and a debt register from `20261104-001324-runmat-init-mode`;
  this feature extends them rather than adding a second mechanism.
- The personal `~/Documents/MATLAB/startup.m` is not edited; the RunMat start-up is a separate artefact.
- Gurobi 13.0.3 and MOSEK 11.2, the versions optSolver targets, are installed and licensed on the test machine.

## Traceability

| Requirement / scenario | Test | Source |
|---|---|---|
| US1, FR-001-FR-005, SC-001, SC-002, SC-004 | harness run records and MATLAB fast-mode `testAll` comparison | test/testAll.m, harness |
| US2, FR-007-FR-010, FR-015, SC-003 | new solver interface tests under test/verifiedTests/base/solvers/ | solveCobraLP, solveCobraQP, solveCobraCLP, changeCobraSolver |
| US3, FR-006 | start-up check in the harness | RunMat start-up |
| US4, FR-011-FR-013, SC-005-SC-007 | failure records and dependency list in this feature directory | — (no source function) |
| FR-014 | RunMat debt re-check | test/runtimeCompatibility/RunMat |
