# REQ-085: a MEX function cannot be called from a script started with run()

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-19). To: RunMat (spec repo only if no
approved spec covers calling a MEX function from a script).

## Observed (runmat-3afb52c71)

Reproducer: `results/20261115-runmat-testall-optsolver/probe/rc/mexthread/seg/mexMain.m` (+ `results/20261115-runmat-testall-optsolver/probe/rc/mexthread/tests/mexTestScript.m`), in the COBRA repo
`/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

- In a function: `optsolver_solve('capabilities')` (COBRA's optSolver MEX gateway, built with `runmat mex`) works.
- In a script started with `run(f)` from a function: the same call raises
  `RunMat:Foreign:ExecutionStackViolation: in-process MEX invocation requires the process thread stack`.

## COBRA impact

COBRA runs every test as a script started with `run()` (test/runScriptFile.m), so no test can solve an LP or QP
through `optSolver_gurobi`/`optSolver_mosek` even after REQ-032/049/050/048/079 land. In the forecast run with all
known workarounds the same error stops testMOMA, testOptimizeCbModel, testSurfNet, testRobustnessAnalysis,
testMultiProductionEnvelopeInorg, testOptGene, testSimpleOptKnock, testSingleProductionEnvelope. Rank 2 (solver
selection).
