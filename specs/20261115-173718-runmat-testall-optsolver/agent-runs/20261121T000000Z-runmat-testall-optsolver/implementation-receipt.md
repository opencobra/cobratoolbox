# Implementation receipt: 20261115-173718-runmat-testall-optsolver

## Prompt

`/speckit-implement` for feature 20261115-173718-runmat-testall-optsolver (approved at Gate 2: "Approve all, apply
fixes"), with scope additions T037–T040 approved during the run, and the maintainer's later instructions to drive
matlab-interface-spec and RunMat until COBRA's testAll runs under RunMat. Closed on 2026-11-21 by the maintainer:
"the runmat developers have agreed to use their framework to implement enough for cobra testAll to run successfully.
Therefore, discontinue the current runmat effort."

## Final response

The COBRA-driven RunMat effort is discontinued. COBRA keeps the reusable harness
(`test/runtimeCompatibility/RunMat/`: `runTestAllRunMat.sh` with `--jobs` shard pool, `runmatStartup.m`,
`compareRunMatMatlab.sh`), the opt-in result hooks in `testAll`/`runTestSuite`, and the `optSolver_gurobi` /
`optSolver_mosek` solvers through the `optsolver_solve` MEX gateway. Under RunMat, 115 of 631 tests pass on
`runmat-3afb52c71` with the test runner patched by the probe overlay (82 at the first full run). Every gap found
(REQ-018..085) has an approved matlab-interface-spec specification; the request register records them for the RunMat
developers. Merged into develop (31b813569) and pushed.

## Diff summary

- `test/runtimeCompatibility/RunMat/`: harness, start-up, comparison, README, env template, debt register.
- `test/testAll.m`, `test/runTestSuite.m`: opt-in hooks (`COBRA_RUNMAT_RESULTS`, `COBRA_RUNMAT_LIST_ONLY`); path-keyed test ids.
- `initCobraToolbox.m`: optSolver solver registration; `which`-based CBTDIR.
- `src/base/solvers/optSolver/`: `optsolver_solve.c` gateway, `solveOptSolverProblem.m`, `isOptSolverBackendAvailable.m`, `buildOptSolverMex.sh`.
- `src/base/solvers/solveCobraLP.m`, `solveCobraQP.m`, `mapSolverStatus.m`, `changeCobraSolver.m`: optSolver dispatch and status mapping.
- `src/dataIntegration/transcriptomics/FASTCORE/fastcc.m` (SPECKIT OVERRIDE, 3bec32e20), `LP7.m` (47766ffdc, separate session).
- Tests: `testOptSolverInterface.m` (+ reference data), `testMapSolverStatus.m` rows; deleted duplicate `testCreateBIGraph.m` (T037); `refData_distributedFBA.mat` re-saved as v7 (T040).
- `specs/20261115-173718-runmat-testall-optsolver/`: spec, plan, tasks, contracts, requests REQ-001..085, measurements, research (builtin inventory).

## Tests

- MATLAB R2026a: baseline 603 passed / 0 failed / 28 skipped; after the change 603/0/28 plus `testOptSolverInterface` (SC-004 held). `testFASTCC`, `testFASTCORE` pass after the fastcc fix.
- RunMat full-suite runs (probe overlay for the test runner): 82 → 82 → 82 → 111 → 115 passed of 631 (`measurements/runmat-testall-progress.md`).

## Unresolved issues

- COBRA's unpatched testAll still stops in RunMat (REQ-028, REQ-018, REQ-029/034, REQ-036 open in RunMat).
- No solver can be selected under RunMat (REQ-032, 049, 050, 048, 079, 085).
- T027 (closure loop), T034 (memory measurement), T038 (runmat.toml) discontinued.
- Latent COBRA bugs found via spec observations (fail in MATLAB too): printRxnFormula.m:222-224/230-232, xls2model.m:102, cobraFitGauss1.m:202, four `fgetl` `~= -1` loops — to fix through Spec Kit.
