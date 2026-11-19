# REQ-071: 2-D slice assignment from a vector of the other orientation

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

## Observed

`D(2:end,1) = 1:3`, `D(1,2:end) = (1:3)'` -> "shape mismatch for slice assign". Repro `results/20261115-runmat-testall-optsolver/probe/rc/layer3/analysis/repro/L3C-vector-assign-orientation`.

## COBRA trigger

calcDist.m:9-14 (findMatchingFieldEntries); common idiom.

Impact: several.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
