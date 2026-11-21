# REQ-079: calling an anonymous function whose body calls a zero-output function fails, including in onCleanup

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (toolboxFree/tools; MATLAB results still to be observed by the spec repo) (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

## Observed

`f = @() noOut(2); f();` and `c = onCleanup(@() noOut(1)); clear c` -> "TooManyOutputs: semantic function noOut expected 0 outputs, got 1" (with varargout: unassignedOutputs). Builtins inside work. Repro `results/20261115-runmat-testall-optsolver/probe/rc/layer3/toolsfree/repro/L3-anon-calls-no-output-fn`.

## COBRA trigger

87 `onCleanup(@...)` uses in src/test, several wrapping no-output COBRA functions: `CobraSolverState.restore` (solveCobraLP.m:151 — every solve after REQ-032), removeStandIn, cleanUpSandbox, restoreSystemState, restoreCbtEnv.

Impact: solver selection and many tests.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
