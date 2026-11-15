# Implementation Review

## Summary

- **Harness**: one command runs `testAll` under RunMat with no MATLAB and writes one result line per test. It
  restarts after a crash or time-out. A RunMat start-up (`runmatStartup.m` plus an uncommitted `runmat.env`)
  replaces the personal `startup.m`.
- **New solvers**: `optSolver_gurobi` (LP, QP) and `optSolver_mosek` (LP, QP, and CLP registration) go into
  `solveCobraLP` and `solveCobraQP`. They call a RunMat builtin `optsolver_solve` that links the optSolver Rust
  crate directly; the builtin is requested from RunMat as REQ-001.
- **MATLAB**: unchanged; the new solvers are unavailable there, and the vendor interfaces record the reference
  results.
- **Failures**: every RunMat failure is classified and routed as a prompt file in the target repository (RunMat,
  `matlab-interface-spec`, variationalKinetics), with copies and an open/met register here. This repository's
  agent owns closure.

**Measured starting point (R0)**: RunMat 0.6.2 starts once it is given `libhdf5.so.103`. With
`initCobraToolbox(false,'runmat')` it stops after 7 s at `Undefined function: changeCbMapOutput`.

## Embedded Core Commands Completed

- constitution: checked (II, IV, V, VII, VIII-Runtime, IX)
- specify: 2026-11-15
- clarify: 4 questions, then two Gate 1 revisions:
  - ownership and request register;
  - optSolver solvers for RunMat only.
- checklist: `requirements.md` (all pass), `harness-solvers.md` (39 items, all pass after fixes)
- plan: research R0-R8, data-model, two contracts, quickstart. Two blocker answers:
  - names `optSolver_gurobi` / `optSolver_mosek`;
  - `solveCobraCLP` lives in variationalKinetics.
- tasks: 31 tasks
- analyze: 0 critical, 1 high (H1), 3 medium (I1, U1, U2), 2 low (C1, A1)

## Cross-Artifact Analysis Summary

- **H1**: QP dual signs in data-model.md contradict the gurobi QP branch. Fix: `y = osense*pi`, `w = osense*rc`.
- **I1**: the MATLAB baseline commit must be this branch's merge base, not a later develop.
- **U1**: the closure loop can span sessions; one receipt per session.
- **U2**: variationalKinetics as a fourth request target needs confirmation.
- **C1**: commit the findings inbox separately.
- **A1**: identify `RUNMAT_BIN` by its `--version` output.

## Proposed Implementation Scope

- **Tasks proposed**: T001-T031.
- **First independently testable slice**: Phases 1-3 (T001-T012). The harness, the start-up and the first
  classified RunMat measurement. No solver-layer change.
- **Files likely to change**:
  - `test/testAll.m`, `test/runTestSuite.m`;
  - `test/runtimeCompatibility/RunMat/{runTestAllRunMat.sh, compareRunMatMatlab.sh, runmatStartup.m,
    runmat.env.template, README.md}`;
  - `src/base/solvers/{solveCobraLP.m, solveCobraQP.m}`, `src/base/solvers/optSolver/solveOptSolverProblem.m`
    (new);
  - `src/base/solvers/statusMapping/mapSolverStatus.m`, `src/base/solvers/getSetSolver/changeCobraSolver.m`;
  - `initCobraToolbox.m`;
  - `test/verifiedTests/base/testSolvers/{testOptSolverInterface.m, optSolverReference.mat, testMapSolverStatus.m}`;
  - this feature directory; `specs/20261104-134231-runmat-init-exploration/findings.md`.
- **Other repositories** (new prompt files only, uncommitted):
  - `../runmat/requests/from-cobratoolbox/`;
  - `../matlab-interface-spec/requests/from-cobratoolbox/`;
  - `variationalKinetics/repo/requests/from-cobratoolbox/`;
  - optSolver only if a request arises.
- **Files that should NOT change**:
  - `external/`, `deprecated/`, submodules, the vendor solver interfaces, analysis functions;
  - `~/Documents/MATLAB/startup.m`;
  - any file in the other repositories other than the prompt files.

## Tests and Validation Expected (narrowest first)

1. `testMapSolverStatus` (optSolver rows), then `testChangeCobraSolver` (exact-name path fix; new solvers
   unavailable in MATLAB).
2. `testSolveCobraLP`, `testSolveCobraQP`, `testCobraSolverState`: results unchanged in MATLAB.
3. `testOptSolverInterface`: skips in MATLAB; under RunMat it passes once REQ-001 is met (SC-003, SC-008).
4. The `testAll` hooks in MATLAB on three tests (unset = identical output).
5. The harness: 5-test subset, then two full runs (SC-001, SC-002); comparison with MATLAB (FR-005).
6. MATLAB fast-mode `testAll` before and after (SC-004).
7. `recheckRunMat.sh`, `checkcode`, `matlab-review-code`, `shellcheck`.

## Blocking Issues

None for the first slice. SC-008 and feature completion depend on REQ-001 being delivered in the RunMat
repository.

## Acceptable Risks

- **Few tests may pass under RunMat** at first: D26-D30 affect hundreds of files, and initialisation stops early
  (R0). The harness still records every test (SC-001), and the gaps become requests.
- **The closure loop is open-ended and crosses repositories.** Its state is always visible in
  `requests/README.md`.
- **A full harness run may take most of a day** with time-outs.
- **The Harvey "default off" feature** (decided 2026-11-15) will change develop meanwhile; I1 covers the baseline.

## Human Approval

- Approved: yes
- Approved option: Approve all T001-T031
- Approved tasks/scope: all; variationalKinetics confirmed as a request target; H1, I1, U2, C1, A1 fixes applied
- Required implementation invocation per constitution: `/speckit-implement` or the agent-assign pipeline
- Date (UTC): 2026-11-15
