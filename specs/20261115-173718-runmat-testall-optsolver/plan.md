# Implementation Plan: Run testAll under RunMat with optSolver_gurobi and optSolver_mosek

**Branch**: `20261115-173718-runmat-testall-optsolver` | **Date**: 2026-11-15 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/20261115-173718-runmat-testall-optsolver/spec.md`

## Summary

`testAll` gets a harness that runs it under RunMat, with no MATLAB, and records one result per test. The harness
restarts after a crash or a time-out and resumes from the next test (research R4). A RunMat start-up replaces the
personal `startup.m`: a local, uncommitted shell configuration plus `runmatStartup.m` (R5).

Two new solvers, `optSolver_gurobi` (LP, QP) and `optSolver_mosek` (LP, QP, CLP registration), join the solver
registry. `solveCobraLP` and `solveCobraQP` route them to `optsolver_solve`, a C MEX gateway in
`src/base/solvers/optSolver/` built with `runmat mex` and linked to a C interface that optSolver adds as its own
feature (R1, REQ-001; contract `contracts/optsolver-mex.md`). RunMat implements only MATLAB built-ins (constitution
v1.9.0), so nothing solver-specific is asked of it. The gateway adds no data copy of its own, keeps the backend
environment between solves and takes a memory limit (FR-019). In MATLAB the MEX file is not on the path, the new
solvers are unavailable and nothing changes.

Every RunMat failure is classified. Builtin gaps go to `matlab-interface-spec`, RunMat language and runtime defects
to RunMat, and `solveCobraCLP` routing to variationalKinetics, all as prompt files written in those repositories,
with copies and an open/met register in this feature's `requests/` (R6). Where the user has authorised it, a
subagent carries a request through the target repository's own process and constitution: the optSolver C
interface (REQ-001) and the `mfilename` builtin with the system-HDF5 build of RunMat (REQ-002). This repository's agent follows each
request to closure (FR-018).

## Technical Context

**Language/Version**:
- MATLAB-language toolbox code, run in MATLAB R2026a (reference) and RunMat 0.6.2 (`../runmat` `dabf48a44`);
- POSIX shell and awk for the harness;
- C for the MEX gateway (standard MEX API), built with `runmat mex`;
- Rust only in other repositories' features (optSolver's C interface, RunMat builtins).

**Primary Dependencies**:
- RunMat (CLI `runmat run`, `runmat mex`, `RUNMAT_PATH`), built against the system HDF5;
- optSolver (`../optSolver`) with its C interface feature (REQ-001), Gurobi 13.0.3 and MOSEK 11.2, through the
  `optsolver_solve` MEX gateway;
- the vendor MATLAB interfaces (`gurobi.m`, `mosekopt`), unchanged, for MATLAB and for the reference results.

**Storage**:
- results under `results/runmat-testAll/<UTC>/` (gitignored);
- the reference fixture beside its test;
- the request register in `requests/`.

**Testing**:
- MATLAB fast-mode `testAll`, before and after (SC-004);
- `testOptSolverInterface` (new; skips in MATLAB);
- `testMapSolverStatus` and `testChangeCobraSolver` (extended);
- two harness runs (SC-001, SC-002);
- `recheckRunMat.sh`.

**Target Platform**: Linux x86_64, this machine.

**Project Type**: toolbox (library) plus test harness.

**Performance Goals**:
- no change in MATLAB;
- under RunMat, a full harness run finishes in one working day; the per-test limit is 1,800 s.

**Constraints**:
- MATLAB behaviour identical with the opt-ins off;
- no runtime detection;
- the clean room (no MATLAB output to the RunMat repository);
- other repositories receive prompt files; any other change there goes through that repository's own process,
  by its maintainer or a user-authorised subagent under its constitution (FR-016);
- the Harvey MATLAB run of 20261114-235801 keeps running in this tree, so harness runs must not stop it.

**Scale/Scope**:
- about 630 tests in fast mode;
- 2 new solvers;
- 4 target repositories for requests.

## Constitution Check

- **Scientific code quality**:
  - The solver layer (`solveCobraLP`, `solveCobraQP`, `changeCobraSolver`, `mapSolverStatus`, registry in
    `initCobraToolbox`) gets new branches through the existing abstraction (IV).
  - Statuses are mapped to canonical `.stat`, keeping `.origStat` and `.origStatText`.
  - No analysis code changes.
- **Testing and reproducibility**:
  - narrowest first: `testMapSolverStatus`, then `testChangeCobraSolver`, then `testSolveCobraLP` and
    `testSolveCobraQP` (unchanged results), then `testOptSolverInterface` under RunMat;
  - then fast-mode `testAll` in MATLAB, before and after;
  - then the harness twice;
  - logs go to `results/20261115-runmat-testall-optsolver/`.
- **User experience and diagnostics**:
  - `changeCobraSolver` names why an optSolver solver is unavailable (MEX file absent, ABI mismatch, backend not
    compiled, licence).
  - The start-up prints the solver serving each type.
  - The harness writes provenance and one line per test.
- **Performance and numerical integrity**:
  - optSolver verification stays on, and a failed verification gives `stat = -1`.
  - COBRA's residual checks still run after the solve.
  - No data is densified.
- **External-solver configuration audit**: research R8.
  - Tolerances are passed from `feasTol` and `optTol`, as `setGurobiParam` and `setMosekParam` pass them.
  - Method `Auto`; verification on.
  - Instances: the R7 reference set and the solver tests.
- **Spec-driven scope control**: files to edit are listed under Project Structure.
  - **Read-only**: `external/`, `deprecated/`, submodules, the vendor interfaces, `getNullSpace.m`, every
    analysis function, `~/Documents/MATLAB/startup.m`, and the RunMat, optSolver, matlab-interface-spec and
    variationalKinetics trees, except for prompt files and changes made through those repositories' own processes
    (FR-016); `getCobraSolverParams.m`.
  - **New dependency**: optSolver's C interface (optSolver feature 005-c-abi), linked only into the RunMat-built
    MEX file, which is absent in MATLAB.
- **MATLAB coding standards**:
  - no `evalc`; no `nargin` in new code (use `exist` or `isempty` guards);
  - warnings visible; `try`/`catch` rethrows with the stack;
  - no `{}` literals in new code (D26);
  - new functions take full argument lists (D29).
- **Parameter-setting fidelity**: N/A (no ported or literate output).
- **Alternative-runtime debt and scope boundary**: VIII-Runtime applies to any workaround; nothing non-MATLAB is
  requested as a RunMat builtin.
  - **Not debt**:
    - The optSolver solvers are a solver interface, selected by name and found by a capability check.
    - The `COBRA_RUNMAT_RESULTS` / `COBRA_RUNMAT_LIST_ONLY` hooks serve both runtimes; MATLAB uses them for the
      comparison.
    - The `optsolver_solve` MEX gateway is a solver bridge (IV), not a workaround: it is present only where it is
      built and put on the path, and is not a RunMat builtin (VIII-Runtime scope boundary).
    - Removing the stale D6/D24 branch of `initCobraToolbox`, if the re-check reports it removable, pays off debt.
  - **Debt**: if a new RunMat workaround proves unavoidable, it gets a marker, a register entry and a reproducer,
    and `recheckRunMat.sh` runs.
- **Artifact placement** (IX):
  - harness scripts, the start-up and the template in `test/runtimeCompatibility/RunMat/`, beside the existing
    re-check;
  - the solver helper in `src/base/solvers/optSolver/`;
  - the fixture beside its test;
  - run output in `results/` (gitignored);
  - research scripts in this feature's `research/`;
  - prompt copies and the register in `requests/`.

**Post-design re-check** (Gate 2 revision, constitution v1.9.0): all items pass.

## Project Structure

### Documentation (this feature)

```text
specs/20261115-173718-runmat-testall-optsolver/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md, human-loop.md
├── contracts/optsolver-mex.md, contracts/harness-interface.md
├── checklists/requirements.md, checklists/harness-solvers.md
├── research/recordOptSolverReference.m      (MATLAB; writes the reference fixture)
├── requests/README.md                        (register) and REQ-NNN-*.md copies
└── tasks.md                                  (/speckit-tasks)
```

### Source Code (repository root)

```text
test/runtimeCompatibility/RunMat/
├── runTestAllRunMat.sh        new: driver (R4)
├── compareRunMatMatlab.sh     new: comparison (FR-005)
├── runmatStartup.m            new: start-up replacement (R5)
├── runmat.env.template        new: local configuration template
└── README.md                  new or extended: how to run
test/testAll.m                 edit: pass the result-file hooks through (opt-in)
test/runTestSuite.m            edit: write result lines and the current-test marker (opt-in), list-only mode
src/base/solvers/optSolver/solveOptSolverProblem.m   new: COBRA ↔ optsolver_solve mapping (data-model)
src/base/solvers/optSolver/optsolver_solve.c         new: C MEX gateway (contracts/optsolver-mex.md)
src/base/solvers/optSolver/buildOptSolverMex.sh      new: builds the gateway with runmat mex, outside the repo
src/base/solvers/solveCobraLP.m, solveCobraQP.m       edit: optSolver_gurobi / optSolver_mosek cases
src/base/solvers/statusMapping/mapSolverStatus.m      edit: optSolver cases (LP, QP)
src/base/solvers/getSetSolver/changeCobraSolver.m     edit: availability cases only
initCobraToolbox.m                                     edit: SOLVERS entries, agent/runmat presence check, and
                                                       the D6/D24 root branch if the re-check reports it removable
test/verifiedTests/base/testSolvers/testOptSolverInterface.m  new
test/verifiedTests/base/testSolvers/optSolverReference.mat    new fixture
test/verifiedTests/base/testSolvers/testMapSolverStatus.m     edit: optSolver rows
```

**Structure Decision**: everything stays inside the existing solver layer and the existing RunMat compatibility
folder; there is no new top-level folder.

## Phases (for /speckit-tasks)

1. **Baselines**: MATLAB fast-mode `testAll` on develop `22d753ccc`; a first harness run with `--no-solvers`
   (once the driver exists).
2. **Harness and start-up** (US1, US3): hooks in `runTestSuite`/`testAll`; the driver; the comparison; the
   template; the start-up. Validate on a small `--tests` subset, then a full run.
3. **Solver layer** (US2): registry, availability, MEX gateway and build script, mapping helper, LP/QP branches,
   status mapping,
   MATLAB tests, reference fixture.
4. **Requests** (US4): REQ-001 (optSolver C interface) and REQ-002 (`mfilename`, system HDF5), carried by
   user-authorised subagents; REQ-003 (variationalKinetics `solveCobraCLP`), and requests
   from the classified failures of the first full run; the register.
5. **Closure loop** (FR-018): when a request is met, re-test and update the register. This phase ends the feature
   only when SC-001 and SC-008 hold. It may span several sessions; it is tracked in `requests/README.md`.

## Complexity Tracking

No constitution violations.
