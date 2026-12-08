# Research: RunMat testAll harness and optSolver solvers

Phase 0 for `20261115-173718-runmat-testall-optsolver`. Facts come from three read-only surveys made on
2026-11-15 (RunMat `dabf48a44`, 22 uncommitted files; optSolver `5ab7f0c`; this repository `014e64c4a`) and from
one probe run. File references are to those trees.

## R0. Starting state (measured)

- **RunMat binary**: `../runmat/target/release/runmat`, `runmat 0.6.2`. It was linked against an Anaconda HDF5
  and needs `libhdf5.so.103`, which Ubuntu installs only as `libhdf5_serial.so.103`. Decision (Gate 2 revision):
  RunMat is rebuilt against the system HDF5 (`HDF5_DIR=/usr/lib/x86_64-linux-gnu/hdf5/serial`), so the harness
  needs no HDF5 folder. A symlink folder was confirmed to work in the meantime.
- **Initialisation probe**: `runmat run probeInit.m` with `COBRA_CI=1`, `COBRA_RUNMAT=1`, calling
  `initCobraToolbox(false, 'runmat')` on this checkout. It stops after 7 s with
  `Undefined function: changeCbMapOutput` (`RunMat:UndefinedFunction`). The function exists at
  `src/visualization/maps/ReconMap/changeCbMapOutput.m`.
  - **Cause (measured)**: in RunMat mode `initCobraToolbox` sets its root with `mfilename('fullpath')`
    (`initCobraToolbox.m:129-132`, markers D6 and D24). In RunMat 0.6.2, `mfilename('fullpath')` inside a function
    returns the path of the script `runmat run` started, so the root is the probe's folder and nothing under `src/`
    is added. `genpath`, `addpath`, `which` and the call itself all work.
  - **Wrong builtin** → `mfilename` is specified in `matlab-interface-spec` and fixed in RunMat by a user-authorised
    subagent (REQ-002).
  - **Subagent results (2026-11-15)**: the `mfilename` specification is drafted in `matlab-interface-spec`
    (branch `n17-mfilename`, `c567d72`, 53 MATLAB cases), awaiting that repository's approval gate; the RunMat
    fix waits for it. Further RunMat defects seen there, each needing its own request: `mfilename` returns a
    string, not char; option matching ignores case; a script on the path called from a function fails with
    `RunMat:FunctionNameMismatch`; an anonymous function returned from a path function fails with
    `RunMat:UndefinedSemanticFunction`.
  - **System-HDF5 build (done, no RunMat change needed)**: `HDF5_DIR=/usr/lib/x86_64-linux-gnu/hdf5/serial
    cargo build-no-occt --release` with Anaconda removed from `PATH` and the `CONDA_*` variables unset. The binary
    needs `libhdf5_serial.so.103` and runs with no `LD_LIBRARY_PATH`
    (`../runmat/.claude/worktrees/mfilename-fix/target/release/runmat`, unmodified `dabf48a44`).
  - **Stale workaround**: in 0.6.2, `which('initCobraToolbox')` returns the right path, so the D6/D24 branch may be
    removable. `recheckRunMat.sh` decides; a removable entry is removed with its workaround (VIII-Runtime).
- **Debt register** (`test/runtimeCompatibility/RunMat/debtRegister.md`, measured at v0.6.2 `ebc6509f3`): seven
  workarounds (D5, D6, D10, D24) and five blocking defects without a workaround:
  - D26 `{}` literal, 417 files;
  - D27 `nargin` in path functions, 421 files;
  - D28 globals read but not assigned, 323 files, including the solver registry;
  - D29 calls with fewer arguments than declared, 447 files;
  - D30 `obj.method(c{:})`, 109 files.
- **Findings inbox** (`specs/20261104-134231-runmat-init-exploration/findings.md`, untracked): X1-X28. With scratch
  bypasses, initialisation ran to exit 0 (X25, X28). X13: under RunMat no solver passes the `changeCobraSolver`
  validation solve.

**Consequence**: `testAll` will not pass much under RunMat at first, and many failures are RunMat language defects
rather than builtin gaps. The harness must survive that (R4), and every failure must be routed (R6).

## R1. How RunMat code reaches optSolver (revised at Gate 2)

**Decision**: a C MEX gateway `optsolver_solve` in this repository (`src/base/solvers/optSolver/`), built with
`runmat mex`, linked to a C interface that optSolver adds as its own feature (REQ-001). The contract is
`contracts/optsolver-mex.md`.

**Rationale**:
- Constitution v1.9.0 (VIII-Runtime scope boundary): RunMat implements only MATLAB built-ins. `optsolver_solve` is
  not one, so it cannot be a RunMat builtin, which was the first design.
- `.m` code reaches compiled code only through RunMat builtins or MATLAB mechanisms RunMat implements: MEX and
  `loadlibrary`/`calllib`. Both cross a C boundary, because Rust has no stable ABI between separately built
  binaries.
- RunMat loads MEX modules built by `runmat mex` (`crates/runmat-mex/src/loader/module.rs:276-330`), which accepts
  `-I`, `-L`, `-l` and `LDFLAGS=` (`build/arguments.rs:72-116`). The gateway source is standard MEX C.
- Cost: compared with a builtin, at most one extra copy of A, if RunMat's MEX conversion copies sparse buffers
  (`conversion.rs:454-500`; to be measured). That is about 16 bytes per non-zero, small beside the backend's own
  model copy and its factorisation. Per-call overhead is microseconds. The cost that matters is creating a backend
  environment for every solve, so the gateway keeps it (FR-019).
- Over-size problems: Gurobi and MOSEK need the model in memory, whatever the route. A memory limit makes them fail
  with a status rather than be killed (FR-019). The harness also survives a killed test (R4).

**Alternatives rejected**:
- *RunMat builtin linking optSolver*: fastest in principle, but outside RunMat's scope (constitution v1.9.0).
- *Rust shim crate in this repository*: no optSolver change, but a Rust build in this repository and a C interface
  that other callers could not reuse (user's choice, 2026-11-15).
- *loadlibrary/calllib*: needs a clang frontend at load time and a child-process host, and passes every array as raw
  pointers.

## R2. Solver names and registry

**Decision**: `optSolver_gurobi` and `optSolver_mosek` (the user's choice; hyphens are not valid struct field
names, and the registry `SOLVERS` uses names as fields).
- `optSolver_gurobi`: LP, QP. Gurobi through optSolver supports only quadratic, rotated quadratic, non-negative and
  zero cones, while the conic problems in use need exponential cones, so it does not register CLP.
- `optSolver_mosek`: LP, QP, CLP.
- MILP: neither (clarified). optSolver's own `004-milp-interface` is in draft; when it lands, MILP is a follow-up.

**Changes** (`initCobraToolbox.m:516-633`, `changeCobraSolver.m`, `getAvailableSolversByType.m` unchanged):
- Add both to `SOLVERS` with `.type` and `.categ`.
- Availability: a case in `changeCobraSolver`'s `switch solverName` (:451-518) that is true when
  `exist('optsolver_solve','file') == 3` and `optsolver_solve('capabilities')` reports the backend available. The same check is used in agent/runmat
  mode (`isAgentSolverInstalled`, :1089-1118). In MATLAB the MEX file is not on the path, so both solvers are
  unavailable (US2 scenario 4). This is a capability check, not a runtime test (VIII-Runtime): the MEX folder is on
  the path only when the RunMat start-up adds it.
- **Vendor path matching is left unchanged** (user, Gate 2 revision). `changeCobraSolver` adds vendor folders by
  substring (`contains(solverName,'gurobi')` :408, `'mosek'` :430), so selecting `optSolver_gurobi` or
  `optSolver_mosek` also adds the vendor Gurobi or MOSEK MATLAB folder. Nothing in it is called; this is harmless.

## R3. Problem mapping (LP, QP) and status

- **LP** (`solveCobraLP.m`): the rows come from `csense` E/L/G, which map onto optSolver `SenseRhs` bytes `=`, `<`,
  `>`. The sense follows `osense` (`-1` maximise). Duals: COBRA's `y` and `w` follow the gurobi branch's convention
  (`y = osense*pi`, `w = osense*rc`). optSolver's convention is z = c + Qx − Aᵀy, so the wrapper converts signs
  exactly as the gurobi branch does, and the residual checks at :1576-1616 confirm it.
- **QP** (`solveCobraQP.m`): COBRA minimises `osense*c'x + 0.5*x'Fx`. Map to `Sense::Minimise`, `c = osense*c`,
  `Q = tril(F)` (optSolver takes the lower triangle of the symmetric matrix and minimises ½xᵀQx).
- **CLP**: `solveCobraCLP` lives in the variational kinetics repository, not here. This repository only registers
  `optSolver_mosek` for CLP; routing `solveCobraCLP` to it is requested there (REQ-003). No COBRA test solves CLP.
- **Status** (FR-008), mapped in `mapSolverStatus.m` under new cases:
  - `Optimal` with verification `Verified` → 1;
  - `Optimal` with `PartiallyVerified` → 3;
  - `Infeasible` → 0;
  - `Unbounded` → 2;
  - `Optimal` with verification `Failed` → -1. optSolver documents a failed verification as untrusted even when
    the status is `Optimal`;
  - everything else → -1, including `InfeasibleOrUnbounded`, `StoppedAtLimit`, `NumericalDifficulty` and
    `NotSolved`.
  - `.origStat` holds the status name; `.origStatText` holds the status, the limit reason and the verification
    verdict.
- **Parameters**: `feasTol` → `primal_feasibility_tolerance` and `dual_feasibility_tolerance`; `timeLimit` →
  `time_limit`; `printLevel > 0` → `solver_log`. `optTol` has no optSolver field, so it goes through `raw`: Gurobi
  `OptimalityTol`, MOSEK the same parameters `setMosekParam` sets for `optTol`. Each parameter the backend rejects
  (`Error::Unsupported`) is reported as a warning naming it (FR-009).

## R4. Harness design

**Decision**: a shell driver, `test/runtimeCompatibility/RunMat/runTestAllRunMat.sh`, that runs `testAll` under
RunMat in one process and restarts after a crash or a time-out.
- `testAll` with `COBRA_RUNMAT=1` appends one line per finished test to a result file named by
  `COBRA_RUNMAT_RESULTS` (test, status, time, reason). It also writes the name of the test it is starting to a
  marker file. The change is in `runTestSuite.m`, behind the same opt-in.
- The driver watches the marker. When a test exceeds the per-test limit (default 1,800 s), or the process dies,
  the driver records that test as `not runnable` with the reason and restarts `testAll` on the remaining tests
  (`COBRA_TESTS`, which already filters by regular expression).
- The test list comes from `testAll`'s own discovery, written once at the start (`COBRA_RUNMAT_LIST_ONLY=1`). If
  RunMat cannot get that far, the driver lists the tests itself with the same pattern (`verifiedTests/**/test*.m`)
  and says so.
- Fast mode is used, as in the MATLAB comparison.
- **Why not one process per test**: initialisation would run about 630 times. **Why not one process for the whole
  run**: one crash would end it (FR-003).

**Comparison** (FR-005): `compareRunMatMatlab.sh` (awk) reads the RunMat result file and a MATLAB result file from
the same driver format. On the MATLAB side, the same `COBRA_RUNMAT_RESULTS` line writing is used under MATLAB with
`COBRA_RUNMAT` off. It lists status differences and the tests present in only one file.

**Provenance** (FR-004): a header of commit, dirty flag, RunMat binary path, `runmat --version`, RunMat commit,
solvers available, configuration file path and time limit. No licence contents.

## R5. Start-up replacement

RunMat has no `startup.m` auto-run (`crates/runmat-cli`); paths come from `RUNMAT_PATH` or `addpath`.
- **Shell side**: `test/runtimeCompatibility/RunMat/runmat.env.template` lists `RUNMAT_BIN`, `OPTSOLVER_LIB_DIR`
  and `OPTSOLVER_INCLUDE_DIR` (optSolver's C interface), `OPTSOLVER_MEX_DIR`, `GUROBI_HOME`, `GRB_LICENSE_FILE`, `MOSEK_BINDIR`, `MOSEKLM_LICENSE_FILE` and `COBRA_MODELS_DIR`.
  - The local copy lives outside the repository: `${COBRA_RUNMAT_ENV:-$HOME/.config/cobratoolbox/runmat.env}`.
  - The driver sources it and builds `LD_LIBRARY_PATH` from `$OPTSOLVER_LIB_DIR`, `$GUROBI_HOME/lib` and
    `$MOSEK_BINDIR`, for the RunMat process only. No HDF5 folder: RunMat links the system HDF5.
- **Language side**: `test/runtimeCompatibility/RunMat/runmatStartup.m` adds the toolbox root and
  `$OPTSOLVER_MEX_DIR` when it holds `optsolver_solve`, runs
  `initCobraToolbox(false, 'runmat')`, selects `optSolver_gurobi` for LP and QP and `optSolver_mosek` for CLP where
  available, and prints which solver serves each type. A missing value is named and the start-up carries on (US3
  scenario 2).
- **Mapping from the personal `startup.m`**:
  - Gurobi and MOSEK environment → `runmat.env`;
  - `initCobraToolbox(false,'agent')` → `'runmat'` mode;
  - `changeCobraSolver('gurobi','all')` and `('mosek','CLP')` → the optSolver equivalents;
  - model and tutorial paths → `COBRA_MODELS_DIR`;
  - Julia, desktop settings, variational kinetics paths and `shareMATLABSession`: not needed for `testAll`, left
    out.

## R6. Failure routing and requests

**Classes** (FR-011, extended; the spec is updated):
- **missing builtin** and **wrong builtin** → `matlab-interface-spec` request;
- **RunMat language or runtime defect** (parser, `nargin`, globals, `{}`, crashes) → RunMat request;
- **COBRA defect** → a follow-up feature in this repository, not fixed here;
- **unclassified** → stays open until classified.

**Where prompts go**: in each target repository, `requests/from-cobratoolbox/REQ-NNN-<slug>.md`. None of these
repositories has an inbox, so this is the one location FR-016 asks for. Where the user has authorised a subagent
(REQ-001, REQ-002 and later builtin requests), the prompt is also the subagent's brief, and the subagent carries it
through that repository's own process. Otherwise the file is left uncommitted for that repository's maintainer. Copies go to this feature's `requests/`, with
`requests/README.md` as the open/met register (FR-017).

**Requests known now** (revised at Gate 2):
- REQ-001, optSolver: a C interface (header and library) over the existing Rust API, with zero-copy input,
  environment reuse, a memory limit and an ABI version. Written as an optSolver feature by a user-authorised
  subagent under optSolver's constitution.
- REQ-002, matlab-interface-spec then RunMat: `mfilename` inside a function returns the running script's path (R0).
  Specified and implemented by a user-authorised subagent under each repository's constitution. The same subagent
  builds RunMat against the system HDF5.
- REQ-003, variationalKinetics: route `solveCobraCLP` to `optSolver_mosek` (confirmed at Gate 2).
- Further requests come from harness runs. Existing RunMat defect report rows (D26-D30, RunMat defects in X-rows)
  are referenced, not duplicated.

**Clean room**: RunMat prompts describe RunMat's behaviour and the optSolver interface only. Specification prompts
for `matlab-interface-spec` record RunMat's observed behaviour and leave MATLAB observation to that repository's
process. MATLAB-recorded solver references stay in this repository's tests.

## R7. Reference results (FR-015, SC-003)

A research script records, in MATLAB with `gurobi` and `mosek` through the vendor interfaces, the following for a
small LP and QP set:
- the status;
- the objective;
- `x`, `y` and `w`.

The set:
- 3 LP: feasible, infeasible and unbounded;
- the ecoli_core FBA LP;
- 2 convex QP, one with equality and inequality rows.

The results go to `test/verifiedTests/base/testSolvers/optSolverReference.mat`.
`testOptSolverInterface.m` compares against them under RunMat; in MATLAB it raises `COBRA:RequirementsNotMet`
(skipped), because the solvers are unavailable.

## R8. Configuration audit (constitution IV)

| Surface | optSolver default | COBRA today | Setting |
|---|---|---|---|
| Feasibility tolerance | solver default (Gurobi 1e-6; MOSEK interior 1e-8) | `feasTol` 1e-6 | pass `feasTol` to both primal and dual feasibility |
| Optimality tolerance | none (raw only) | `optTol` 1e-6 | raw `OptimalityTol` (Gurobi); MOSEK as `setMosekParam` |
| Time limit | none | `timeLimit` 1e36 (MILP/MIQP list only) | pass when given |
| Method | `Auto` | gurobi/mosek defaults | `Auto`; LP basis returned when the backend gives one |
| Verification | on, factor 10 | COBRA residual checks after the solve | keep both; failed verification → `stat = -1` |
| Threads | solver default | solver default | unchanged |
| Data | CSC borrowed, `usize` indices | sparse `A`, `F` | no densifying; `Q = tril(F)` |

The representative instances are the R7 set, plus the solver tests in `testAll`.
