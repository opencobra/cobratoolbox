# REQ-003: Route solveCobraCLP to optSolver_mosek under RunMat

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: variationalKinetics
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`, which marks
  this request met when the delivered change passes the re-test named under Acceptance.
- **Process**: please take this through this repository's own process and constitution. It is a request, not an
  approved feature.

## Context

The COBRA Toolbox is adding two solvers for RunMat only, `optSolver_gurobi` (LP, QP) and `optSolver_mosek` (LP, QP,
and registered for CLP). Both reach the optSolver Rust library through a MEX gateway, `optsolver_solve`, in COBRA's
`src/base/solvers/optSolver/` (contract: COBRA
`specs/20261115-173718-runmat-testall-optsolver/contracts/optsolver-mex.md`). In MATLAB they are unavailable and
MATLAB keeps the vendor interfaces.

`solveCobraCLP` lives in this repository (`src/matlab/solveCobraCLP/`), so routing CLP problems to the new solver is
a change here.

## Requested

When the selected CLP solver is `optSolver_mosek` (or `optSolver_gurobi` for problems that use only quadratic,
rotated quadratic, non-negative and zero cones), `solveCobraCLP` passes the problem to `optsolver_solve` with the
conic data in the contract's numeric form (`F`, `g`, `coneType`, `coneDim`, `coneAlpha`), and maps the result to its
usual output with the status rules COBRA uses (`mapSolverStatus` cases `optSolver_gurobi` and `optSolver_mosek`).

## Dependencies

optSolver's C interface (optSolver feature `005-c-abi`) and the COBRA gateway built from it.

## Acceptance

A CLP that `solveCobraCLP` solves with `mosek` in MATLAB gives the same status and objective, and primal and dual
values within the feasibility tolerance, with `optSolver_mosek` under RunMat.
