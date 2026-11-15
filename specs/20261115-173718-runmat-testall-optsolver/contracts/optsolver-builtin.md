# Contract: RunMat builtins `optsolver_solve` and `optsolver_capabilities` (REQ-001)

COBRA's solver branches call these builtins. RunMat provides them behind its optional `optsolver` Cargo feature,
which links the `optsolver` crate (`../optSolver`) with its `gurobi` and/or `mosek` features. This contract is
what COBRA relies on. How RunMat implements it is decided in the RunMat repository. Neither builtin is a MATLAB
function, so neither has a `matlab-interface-spec` specification.

## `caps = optsolver_capabilities()`

Returns a struct, with no error when the feature is built:

| Field | Type | Meaning |
|---|---|---|
| `backends` | string array or char rows | backends compiled in: `"gurobi"`, `"mosek"` |
| `gurobi`, `mosek` | struct | per backend: `available` (logical; licence and library load checked by creating an environment), `reason` (char, empty when available), `lp`, `qp`, `conic` (logical), `cones` (char rows of supported cone kinds), `version` (char) |

When RunMat is built without the feature, the name is undefined (`RunMat:UndefinedFunction`); COBRA treats that as
"not installed".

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

Cones are numeric arrays, not cells or struct arrays, so the call works under current RunMat cell defects.

### `options` (struct)

| Field | Default | Maps to |
|---|---|---|
| `backend` | required | `'gurobi'` or `'mosek'` |
| `primalFeasTol`, `dualFeasTol` | solver default | `Options.primal_feasibility_tolerance`, `dual_feasibility_tolerance` |
| `timeLimit` | none | `Options.time_limit` |
| `solverLog` | false | `Options.solver_log` (log printed to the RunMat console) |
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

- An optSolver `Error` is raised as a RunMat error with identifiers `optsolver:invalid`, `optsolver:tooLarge`,
  `optsolver:unsupported`, `optsolver:parameterConflict` or `optsolver:solver`, and optSolver's message.
- `optsolver:unsupported` names the field or problem class. COBRA reports it as a warning and sets `stat = -1`.

### Sign convention

optSolver's own convention is z = c + Qx − Aᵀy (− Fᵀs), with σ = +1 for minimise. COBRA converts signs to its
`y`, `w` convention (see data-model.md).
