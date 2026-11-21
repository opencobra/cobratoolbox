# REQ-052: `exist('v','var')` returns 1 for a local assigned elsewhere in the function but not yet on this path (N4)

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-2 probe (known REQs worked around in overlay copies) on `runmat-933f65ef7`; reproducers under `results/20261115-runmat-testall-optsolver/probe/rc/layer2/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox` (`repro/<id>/main.m`; MATLAB R2026a results recorded on the COBRA side in `repro/matlab-results.txt`).

## Observed

Input arguments behave correctly. Repro `repro/N4*`.

## COBRA trigger

getCobraSolverParams.m (`defaultParamNames`) on every solver call; solveCobraLP/QP `exist('s','var')`. ≈84 src files use `exist` on non-argument locals.

Impact: every solver call.
