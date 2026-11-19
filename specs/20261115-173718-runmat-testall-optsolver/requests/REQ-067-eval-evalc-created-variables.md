# REQ-067: variables created inside `eval('v = ...')` or `evalc('y = f(x);')` cannot be read afterwards; `evalc` of a no-output call fails

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

## Observed

`eval('v = 3'); v` -> "Undefined function: v" although `exist('v','var')` is 1. `evalc('noOutFn(x)')` -> StackUnderflow (function) / TooManyOutputs (script). Repros `results/20261115-runmat-testall-optsolver/probe/rc/layer3/io-solvers/repro/L3B-eval/c1,c3`, `results/20261115-runmat-testall-optsolver/probe/rc/layer3/analysis/repro/L3C-evalc`.

## COBRA trigger

createEmptyFields.m:86, extendModelFieldsForType.m:141 (addReaction, addMetabolite, addGenes, addCOBRAConstraints, mergeTwoModels); 37 test files evalc a no-output function, 47 assign inside evalc (testPrintMetRxnInfo, testPrintHyperlink, testMetsToKeep, testMergeTextDataAndData).

Impact: about 80 tests plus core model manipulation.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
