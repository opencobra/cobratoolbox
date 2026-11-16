# Contract: MEX gateway `optsolver_solve` (this repository)

`optsolver_solve` is the COBRA bridge to the optSolver Rust library. It is not a MATLAB built-in, so it lives here
(constitution v1.9.0, VIII-Runtime scope boundary), not in RunMat:

- **Source**: `src/base/solvers/optSolver/optsolver_solve.c`, a C MEX gateway written against the standard MEX
  API (`mex.h`, `matrix.h`) and against optSolver's C interface (header and library from optSolver's own feature,
  REQ-001).
- **Build**: `src/base/solvers/optSolver/buildOptSolverMex.sh`, which runs `runmat mex` with `-I`, `-L` and `-l`
  for optSolver, Gurobi and MOSEK. The binary goes to `$OPTSOLVER_MEX_DIR` (default
  `$HOME/.cache/cobratoolbox/optSolver/`), outside the repository. Generated binaries are never committed (IX).
- **Path**: only `runmatStartup.m` adds `$OPTSOLVER_MEX_DIR`. In MATLAB the function is therefore absent and the
  two solvers are unavailable; MATLAB keeps the vendor interfaces. If that folder is put on MATLAB's path by hand,
  MATLAB cannot load the RunMat-built file; `changeCobraSolver` catches the error and reports the solver
  unavailable with that reason (analyze E1).
- **Data**: the gateway hands RunMat's array buffers to optSolver as borrowed pointers. It makes no copy of its own
  (FR-019). Sparse indices are `mwIndex` (`size_t`), the type `CscRef<usize>` takes.
- **Environment reuse**: the gateway keeps one backend environment per backend in static storage between calls and
  frees it in a `mexAtExit` handler, so the licence check runs once per session.
- **Memory**: `options.memLimitGB` sets the backend memory limit through optSolver's C interface. Exceeding it
  returns a status; it never ends the process.

## `caps = optsolver_solve('capabilities')`

Returns a struct and never errors once the MEX file loads:

| Field | Type | Meaning |
|---|---|---|
| `abiVersion` | double | optSolver C interface version as major + minor/1000; the gateway refuses a different major version with `optsolver:abi` (a newer minor version is compatible) |
| `backends` | char rows | backends compiled in: `gurobi`, `mosek` |
| `gurobi`, `mosek` | struct | per backend: `available` (logical; licence and library load checked by creating the environment that is then kept), `reason` (char, empty when available), `lp`, `qp`, `conic` (logical), `cones` (char rows of supported cone kinds), `version` (char) |

When the MEX file is not on the path (MATLAB, or RunMat before the build), `exist('optsolver_solve','file')` is not
3 and COBRA treats the solvers as not installed.

## `out = optsolver_solve(problem, options)`

### `problem` (struct)

| Field | Required | Type | Meaning |
|---|---|---|---|
| `A` | yes | m x n sparse double | constraint matrix, passed as CSC without densifying |
| `c` | yes | n x 1 double | linear objective |
| `sense` | yes | `'min'` or `'max'` | objective sense |
| `rowLower`, `rowUpper` | yes | m x 1 double | bounds on Ax; equal for equality rows; `-Inf`/`Inf` allowed |
| `lb`, `ub` | yes | n x 1 double | variable bounds |
| `Q` | no | n x n sparse double | lower triangle of the symmetric quadratic term; objective adds ½xᵀQx |
| `gamma` | no | scalar | objective constant |
| `F`, `g` | no | k x n sparse, k x 1 | affine conic map Fx+g |
| `coneType` | with `F` | 1 x p double codes | 1 quadratic, 2 rotated quadratic, 3 primal exponential, 4 dual exponential, 5 primal power, 6 dual power, 7 non-negative, 8 zero, 9 positive semidefinite (svec) |
| `coneDim` | with `F` | 1 x p double | dimension of each cone (order for 9); sums to k |
| `coneAlpha` | power cones | 1 x p double | alpha per cone (ignored otherwise) |

Cones are numeric arrays, not cells or struct arrays, so the call does not depend on RunMat's open cell defects.

### `options` (struct)

| Field | Default | Maps to |
|---|---|---|
| `backend` | required | `'gurobi'` or `'mosek'` |
| `primalFeasTol`, `dualFeasTol` | solver default | `Options.primal_feasibility_tolerance`, `dual_feasibility_tolerance` |
| `timeLimit` | none | `Options.time_limit` |
| `solverLog` | false | `Options.solver_log` (log printed to the RunMat console) |
| `memLimitGB` | none | backend memory limit in GB (10^9 bytes), optSolver `memory_limit_gb`: Gurobi `SoftMemLimit` (the solve stops with status `StoppedAtLimit`, limit `Memory`). MOSEK 11.2 has no such parameter: optSolver rejects it, so `solveOptSolverProblem` warns `COBRA:optSolver:unsupportedParameter` and does not pass it |
| `rawNames`, `rawValues` | none | `Options.raw`; names as char rows, values as double (integer parameters passed as whole numbers) |

### `out` (struct)

| Field | Type | From optSolver |
|---|---|---|
| `status` | char | `Status` variant name, e.g. `'Optimal'`, `'Infeasible'`, `'StoppedAtLimit'` |
| `limitReason` | char | `LimitReason` name or empty |
| `solutionReturned` | char | `'Optimal'`, `'Feasible'`, `'None'` |
| `x`, `y`, `z`, `zl`, `zu`, `s`, `rowActivity` | double columns | as returned; empty when unavailable |
| `objective`, `bound` | double | NaN when absent |
| `verification` | char | `'Verified'`, `'PartiallyVerified'`, `'Failed'` or `'NotRun'` |
| `verificationFailures` | char | names of failed measures, comma-separated |
| `rawStatus` | char | `name=code` pairs, comma-separated |
| `solverName`, `solverVersion` | char | backend identity |
| `solveTime` | double | seconds (`timings.solve`) |

### Errors

- An optSolver error is raised as a MEX error (`mexErrMsgIdAndTxt`) with identifiers `optsolver:invalid`, `optsolver:tooLarge`,
  `optsolver:unsupported`, `optsolver:parameterConflict` or `optsolver:solver`, and optSolver's message.
- `optsolver:unsupported` names the field or problem class. COBRA reports it as a warning and sets `stat = -1`.

### Sign convention

optSolver's own convention is z = c + Qx − Aᵀy (− Fᵀs), with σ = +1 for minimise. COBRA converts signs to its
`y`, `w` convention (see data-model.md).
