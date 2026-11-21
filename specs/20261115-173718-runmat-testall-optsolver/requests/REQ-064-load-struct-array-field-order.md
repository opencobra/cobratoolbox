# REQ-064: loading a MAT struct array assigns field values to the wrong elements (silent)

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

## Observed

MATLAB-saved `struct('a',{1,2,3},'b',{'x','yy','zzz'})` loads in RunMat as `(1|'yy') ('x'|3) (2|'zzz')`. Repro `results/20261115-runmat-testall-optsolver/probe/rc/layer3/io-solvers/repro/L3B-loadstructarr/c1`.

## COBRA trigger

testOptSolverInterface (`optSolverReference.mat`: 1x12 and 1x3 struct arrays); any reference data with struct arrays.

Impact: silent wrong data; all tests loading struct arrays.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
