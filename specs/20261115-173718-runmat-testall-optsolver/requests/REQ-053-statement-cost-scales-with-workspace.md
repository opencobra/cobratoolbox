# REQ-053: performance: every statement costs time in proportion to the cell/string elements held anywhere in the workspace (N13)

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-2 probe (known REQs worked around in overlay copies) on `runmat-933f65ef7`; reproducers under `results/20261115-runmat-testall-optsolver/probe/rc/layer2/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox` (`repro/<id>/main.m`; MATLAB R2026a results recorded on the COBRA side in `repro/matlab-results.txt`).

## Observed

100 iterations of `ischar(x{k})`: 2.0 s with a 20k-string argument in scope, 0.03 s with a scalar. Repro `repro/N13*`.

## COBRA trigger

checkPresentFields spends 74 s on one field of an iJR904-size model; verifyModel takes minutes (seconds in MATLAB); testFBA ≈48 s.

Impact: all model tests (time-outs).

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
