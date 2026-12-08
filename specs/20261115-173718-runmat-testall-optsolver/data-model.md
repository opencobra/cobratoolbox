# Data model

## Harness entities (contracts/harness-interface.md)

- **HarnessRun** (`run.json`)
  - Fields: commit, dirty, runmatBin, runmatVersion, runmatCommit, configPath, solvers (per type), timeLimit,
    started, finished, restarts.
- **TestResult** (`results.tsv` line)
  - Fields: test, status ∈ {passed, failed, skipped, not runnable}, seconds, reason.
  - Rule: `reason` is empty only when the status is passed. Each test selected by `testAll` has exactly one line.
- **FailureRecord** (`failures.tsv` line)
  - Fields: test, class ∈ {missing builtin, wrong builtin, runmat defect, cobra defect, unclassified}, call,
    observed, request.
  - Transitions: unclassified → one of the four classes. A missing builtin, wrong builtin or runmat defect gets a
    `request`. A cobra defect gets a follow-up note in this feature's `requests/README.md` under "This repository".
- **LocalConfig** (`runmat.env`, not committed)
  - Fields: RUNMAT_BIN, OPTSOLVER_LIB_DIR, OPTSOLVER_INCLUDE_DIR, OPTSOLVER_MEX_DIR, GUROBI_HOME, GRB_LICENSE_FILE, MOSEK_BINDIR, MOSEKLM_LICENSE_FILE,
    COBRA_MODELS_DIR.
  - Rules: every path is checked at start; licence files are named, never read into records.

## Request register (`requests/README.md`)

| Field | Values |
|---|---|
| id | `REQ-NNN`, never reused |
| target | `runmat`, `optSolver`, `matlab-interface-spec`, `variationalKinetics` |
| prompt | path in the target repository (`requests/from-cobratoolbox/REQ-NNN-<slug>.md`) and the copy in this folder |
| written | date (UTC) |
| state | `open` or `met` |
| evidence | for `met`: the delivering commit in the target repository and the re-test here (harness run or test log) |
| tests | the tests or failures it addresses |

**Transitions**
- open → met, only with evidence.
- If the delivered change does not fix the failure, the request stays open, a reason is recorded, and a
  follow-up request is written that references it.

## Solver registry additions (`SOLVERS`)

| Name | `.type` | `.categ` | Availability check |
|---|---|---|---|
| `optSolver_gurobi` | LP, QP | active | `optsolver_solve('capabilities').gurobi.available` |
| `optSolver_mosek` | LP, QP, CLP | active | `optsolver_solve('capabilities').mosek.available` |

If `exist('optsolver_solve','file') ~= 3` (MATLAB, or RunMat before the MEX file is built), the solver is not
installed.

## Problem mapping (COBRA → `optsolver_solve`)

### LP (`solveCobraLP` fields A, b, c, lb, ub, csense, osense)

- **Rows**:
  - E: rowLower = rowUpper = b;
  - L: rowLower = -Inf, rowUpper = b;
  - G: rowLower = b, rowUpper = Inf.
- **Sense**: `'max'` if osense = -1, else `'min'`. c is passed unchanged.
- **Back to COBRA**:
  - x = out.x;
  - f = out.objective;
  - y = osense·out.y;
  - w = osense·out.z;
  - s = b − A·x, with zeros on E rows (solveCobraLP's post-processing).
  - The signs follow the gurobi branch (`y = osense*pi`, `w = osense*rc`). They are checked by solveCobraLP's dual
    residual `osense*c − A'y − w` and by the reference test.

### QP (`solveCobraQP` fields A, b, F, c, lb, ub, csense, osense; objective osense·c'x + ½x'Fx, minimised)

- **Objective**: sense `'min'`, c_opt = osense·c, Q = tril(F). Rows as for LP.
- **Back to COBRA**: x; y = osense·out.y; w = osense·out.z, the convention of the gurobi QP branch
  (`solveCobraQP.m:679`, `y = osense*pi`, `w = osense*rc`; analyze H1); f = c'x + ½x'Fx as solveCobraQP computes it.

### Status → `stat` (mapSolverStatus, cases `optSolver_gurobi` and `optSolver_mosek`, types LP and QP)

| out.status | out.verification | stat |
|---|---|---|
| Optimal | Verified | 1 |
| Optimal | PartiallyVerified | 3 |
| Optimal | Failed | -1 |
| Infeasible | any | 0 |
| Unbounded | any | 2 |
| anything else | any | -1 |

- `origStat` = out.status.
- `origStatText` = `"<status>; limit <limitReason>; verification <verification> <verificationFailures>; <rawStatus>"`.

### Parameters → `options`

- `feasTol` → primalFeasTol and dualFeasTol.
- `optTol` → dualFeasTol (overrides the `feasTol` value), as `setGurobiParam` (`OptimalityTol`) and `setMosekParam`
  (dual tolerance) use it (implementation, T019).
- `timeLimit` → timeLimit.
- `memLimitGB` (new optional COBRA solver parameter, default none) → memLimitGB (FR-019).
- `printLevel > 0` → solverLog = true.
- Solver-only fields, with names as in `setGurobiParam` / `setMosekParam` output, → rawNames and rawValues.
- An unsupported parameter: warning `COBRA:optSolver:unsupportedParameter` naming it.
