# Research: RunMat testAll harness and optSolver solvers

Phase 0 for `20261115-173718-runmat-testall-optsolver`. Facts come from three read-only surveys made on
2026-11-15 (RunMat `dabf48a44`, 22 uncommitted files; optSolver `5ab7f0c`; this repository `014e64c4a`) and from
one probe run. File references are to those trees.

## R0. Starting state (measured)

- **RunMat binary**: `../runmat/target/release/runmat`, `runmat 0.6.2`. It needs `libhdf5.so.103` and starts with a
  copy of the Anaconda library on `LD_LIBRARY_PATH`; MATLAB's copy is not needed. The harness takes the HDF5 folder
  from the local configuration (`RUNMAT_LIBS`, as `recheckRunMat.sh` already does).
- **Initialisation probe**: `runmat run probeInit.m` with `COBRA_CI=1`, `COBRA_RUNMAT=1`, calling
  `initCobraToolbox(false, 'runmat')` on this checkout. It stops after 7 s with
  `Undefined function: changeCbMapOutput` (`RunMat:UndefinedFunction`). The function exists at
  `src/visualization/maps/ReconMap/changeCbMapOutput.m`. The cause is not yet classified (a path or compile
  failure is likely; see the open defects D26-D30 below). This is the first harness finding.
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

## R1. How RunMat code reaches optSolver

**Decision**: a native RunMat builtin, `optsolver_solve`, in `runmat-runtime`, depending on the `optsolver` crate
through an optional Cargo feature `optsolver` (forwarded by `runmat-cli`). The COBRA solver branches call it. This
is requested from the RunMat repository (REQ-001); its interface is fixed by this feature's contract
(`contracts/optsolver-builtin.md`).

**Rationale**:
- optSolver's interface is a Rust API (`CscRef`, `Problem`, `Options`, `Solution`); RunMat is Rust and already
  links native libraries behind optional features (`blas-lapack`, `occt-native`; `crates/runmat-runtime/Cargo.toml`
  117-157).
- RunMat's `Value::SparseTensor` is real CSC with `usize` column pointers and sorted row indices
  (`crates/runmat-value/src/array/sparse.rs:4-12`), the layout `CscRef<usize>` borrows. Sparse data passes without
  densifying (FR-009).
- Struct inputs and outputs are `StructValue` field maps (`aggregate/structure.rs`); `linprog.rs` is a template
  builtin that returns a struct.
- optSolver needs no change for this: no C ABI is involved.

**Alternatives rejected**:
- *MEX*: RunMat loads only modules rebuilt with `runmat mex` against its own headers
  (`crates/runmat-mex/src/loader/module.rs:276-330`). It would need an optSolver C ABI plus a C shim; it adds two
  layers for no gain.
- *loadlibrary/calllib*: it needs a C ABI and header in optSolver, a clang frontend at load time and a child-process
  host, and every sparse array as raw pointers.
- *The extension ABI*: it cannot read struct fields or create values (`runmat_extension.h:107-118`).

## R2. Solver names and registry

**Decision**: `optSolver_gurobi` and `optSolver_mosek` (the user's choice; hyphens are not valid struct field
names, and the registry `SOLVERS` uses names as fields).
- `optSolver_gurobi`: LP, QP. Gurobi through optSolver supports only quadratic, rotated quadratic, non-negative and
  zero cones, while the conic problems in use need exponential cones, so it does not register CLP.
- `optSolver_mosek`: LP, QP, CLP.
- MILP: neither (clarified). optSolver's own `004-milp-interface` is in draft; when it lands, MILP is a follow-up.

**Changes** (`initCobraToolbox.m:516-633`, `changeCobraSolver.m`, `getAvailableSolversByType.m` unchanged):
- Add both to `SOLVERS` with `.type` and `.categ`.
- Availability: a case in `changeCobraSolver`'s `switch solverName` (:451-518) that is true when the builtin
  answers `optsolver_capabilities()` without error and reports the backend. The same check is used in agent/runmat
  mode (`isAgentSolverInstalled`, :1089-1118). In MATLAB the builtin does not exist, so both solvers are
  unavailable (US2 scenario 4). This is a capability check, not a runtime test (VIII-Runtime).
- **Defect to fix in passing**: `changeCobraSolver` adds vendor paths by substring (`contains(solverName,'gurobi')`
  :408, `'mosek'` :430, also `'matlab'` :395, `'pdco'` :403). The new names would pick up vendor Gurobi and MOSEK
  path setup. Match exact names instead. In MATLAB this is behaviour-identical for every existing name, because
  none contains another's key except the intended ones (checked against the full name list in the tasks).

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
- **Shell side**: `test/runtimeCompatibility/RunMat/runmat.env.template` lists `RUNMAT_BIN`, `RUNMAT_LIBS` (the
  HDF5 folder), `GUROBI_HOME`, `GRB_LICENSE_FILE`, `MOSEK_BINDIR`, `MOSEKLM_LICENSE_FILE` and `COBRA_MODELS_DIR`.
  - The local copy lives outside the repository: `${COBRA_RUNMAT_ENV:-$HOME/.config/cobratoolbox/runmat.env}`.
  - The driver sources it and builds `LD_LIBRARY_PATH` from `RUNMAT_LIBS`, `$GUROBI_HOME/lib` and `$MOSEK_BINDIR`,
    for the RunMat process only.
- **Language side**: `test/runtimeCompatibility/RunMat/runmatStartup.m` adds the toolbox root, runs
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
repositories has an inbox, so this is the one location FR-016 asks for. The files are written there and left
uncommitted, so each repository's own process decides. Copies go to this feature's `requests/`, with
`requests/README.md` as the open/met register (FR-017).

**Requests known now**:
- REQ-001, RunMat: the `optsolver_solve` and `optsolver_capabilities` builtins behind the `optsolver` feature, per
  `contracts/optsolver-builtin.md`.
- REQ-002, matlab-interface-spec or RunMat: whatever the classification of the R0 initialisation stop
  (`changeCbMapOutput` undefined) shows.
- REQ-003, variationalKinetics: route `solveCobraCLP` to `optSolver_mosek`.
  - This is a fourth repository, the home of `solveCobraCLP` (user, 2026-11-15). Writing a prompt there is the same
    pattern as the other three and is confirmed at Gate 2.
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
