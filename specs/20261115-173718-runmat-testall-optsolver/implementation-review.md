# Implementation Review (Gate 2, revised)

## Summary

- **Harness**: one command runs `testAll` under RunMat with no MATLAB and writes one result line per test. It
  restarts after a crash or time-out. A RunMat start-up (`runmatStartup.m` plus an uncommitted `runmat.env`)
  replaces the personal `startup.m`.
- **New solvers**: `optSolver_gurobi` (LP, QP) and `optSolver_mosek` (LP, QP, and CLP registration) go into
  `solveCobraLP` and `solveCobraQP`. They call `optsolver_solve`, a C MEX gateway in `src/base/solvers/optSolver/`,
  built with `runmat mex` and linked to a C interface that optSolver adds as its own feature (REQ-001). RunMat is
  asked for nothing solver-specific (constitution v1.9.0).
- **Bridge efficiency**: no data copy in COBRA code; the backend environment is kept between solves; a memory limit
  makes an over-size problem fail with a status instead of a killed process (FR-019).
- **MATLAB**: unchanged; the MEX file is not on its path, so the new solvers are unavailable and the vendor
  interfaces record the reference results.
- **Failures**: every RunMat failure is classified and routed. Builtin gaps are specified in
  `matlab-interface-spec` and implemented in RunMat, by user-authorised subagents under each repository's
  constitution. The register in `requests/` tracks open and met requests.

**What changed since the first Gate 2 approval**
- `optsolver_solve` moved from a requested RunMat builtin to a MEX gateway in this repository (constitution v1.9.0).
- The init stop at `changeCbMapOutput` is explained: `mfilename('fullpath')` inside a function returns the running
  script's path in RunMat 0.6.2. It is REQ-002. The D6/D24 root branch in `initCobraToolbox` may now be removable.
- RunMat is rebuilt against the system HDF5; no HDF5 folder in the configuration.
- The `changeCobraSolver` exact-name change is dropped.

**Subagents already running** (user-authorised):
- optSolver C interface, as a new optSolver feature under optSolver's constitution (REQ-001);
- `mfilename` specification in `matlab-interface-spec`, then the RunMat fix and the system-HDF5 build (REQ-002).

## Embedded Core Commands Completed

- constitution: amended to v1.9.0 (21ce3fc92)
- specify / clarify / checklist: 2026-11-15; spec revised with a "Gate 2 revision" clarification session and
  FR-019
- plan: research R0, R1, R2, R5, R6 revised; contract `optsolver-mex.md` replaces `optsolver-builtin.md`
- tasks: 36 tasks (T032-T036 added; T016, T023, T025 revised)
- analyze: re-run, 0 critical, 1 high, 2 medium, 1 low

## Cross-Artifact Analysis Summary

- **C2 (high)**: `plan.md:66` and `:103`, and checklist CHK020, still say other repositories receive prompt files
  only; FR-016 now allows authorised subagents working under those repositories' processes. Fix: align the three.
- **U3 (medium)**: `memLimitGB` is a new COBRA solver parameter; the tasks do not say how it reaches
  `solveOptSolverProblem`. Fix: T019 reads it from the solver-specific parameter struct, which `solveCobraLP` and
  `solveCobraQP` already pass through; `getCobraSolverParams` is not edited.
- **G1 (medium)**: the first Gate 2 approval covered the replaced design; re-approval is needed (constitution VI).
- **E1 (low)**: if `$OPTSOLVER_MEX_DIR` is put on MATLAB's path by hand, MATLAB finds a RunMat-built MEX file it
  cannot load. Fix: T016's `try`/`catch` reports the solver unavailable with that reason; the contract says so.

## Proposed Implementation Scope

- **Tasks proposed**: T001-T036.
- **First independently testable slice**: Phases 1-3 (T001-T012). The harness, the start-up and the first
  classified RunMat measurement. No solver-layer change.
- **Files likely to change**:
  - `test/testAll.m`, `test/runTestSuite.m`;
  - `test/runtimeCompatibility/RunMat/{runTestAllRunMat.sh, compareRunMatMatlab.sh, runmatStartup.m,
    runmat.env.template, README.md}`, and `debtRegister.md` with the D6/D24 reproducers if T036 removes them;
  - `src/base/solvers/{solveCobraLP.m, solveCobraQP.m}`;
  - `src/base/solvers/optSolver/{solveOptSolverProblem.m, optsolver_solve.c, buildOptSolverMex.sh}` (new);
  - `src/base/solvers/statusMapping/mapSolverStatus.m`, `src/base/solvers/getSetSolver/changeCobraSolver.m`
    (availability cases only);
  - `initCobraToolbox.m` (registry, presence check, and the D6/D24 branch only if reported removable);
  - `test/verifiedTests/base/testSolvers/{testOptSolverInterface.m, optSolverReference.mat, testMapSolverStatus.m}`;
  - this feature directory; `specs/20261104-134231-runmat-init-exploration/findings.md`.
- **Other repositories**: prompt files in `requests/from-cobratoolbox/`; beyond that, only the authorised
  subagents' work through each repository's own process.
- **Files that should NOT change**:
  - `external/`, `deprecated/`, submodules, the vendor solver interfaces, analysis functions,
    `getCobraSolverParams.m`;
  - `~/Documents/MATLAB/startup.m`;
  - uncommitted work of others in the RunMat checkout.

## Tests and Validation Expected (narrowest first)

1. `testMapSolverStatus` (optSolver rows), then `testChangeCobraSolver` (new solvers unavailable in MATLAB).
2. `testSolveCobraLP`, `testSolveCobraQP`, `testCobraSolverState`: results unchanged in MATLAB.
3. `testOptSolverInterface`: skips in MATLAB; under RunMat it passes once the gateway is built (SC-003, SC-008),
   including the memory-limit case (FR-019). T034 measures the memory cost of one solve.
4. The `testAll` hooks in MATLAB on three tests (unset = identical output).
5. The harness: 5-test subset, then two full runs (SC-001, SC-002); comparison with MATLAB (FR-005).
6. MATLAB fast-mode `testAll` before and after (SC-004).
7. `recheckRunMat.sh`, `checkcode`, `matlab-review-code`, `shellcheck`.

## Blocking Issues

None for the first slice. T032-T034 and SC-008 wait for optSolver's C interface (REQ-001); the init path step
waits for the `mfilename` fix (REQ-002), though the harness records every test either way.

## Acceptable Risks

- **Few tests may pass under RunMat** at first (D26-D30 and REQ-002). The harness still records every test.
- **The subagents may stop at their repositories' human gates.** Each stop is reported to you with the exact
  invocation needed there.
- **A full harness run may take most of a day** with time-outs.
- **The Harvey "default off" feature** follows this one; I1 covers the baseline.

## Human Approval

- Approved: yes
- Approved option: Approve all, apply fixes (Recommended)
- Approved tasks/scope: T001-T036; C2, U3, E1 applied
- Required implementation invocation per constitution: `/speckit-implement` or the agent-assign pipeline
- Date (UTC): 2026-11-15
