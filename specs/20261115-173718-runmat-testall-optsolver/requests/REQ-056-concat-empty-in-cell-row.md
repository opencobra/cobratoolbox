# REQ-056: concatenation with empty operands in cell rows (N17)

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-2 probe (known REQs worked around in overlay copies) on `runmat-933f65ef7`; reproducers under `results/20261115-runmat-testall-optsolver/probe/rc/layer2/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox` (`repro/<id>/main.m`; MATLAB R2026a results recorded on the COBRA side in `repro/matlab-results.txt`).

## Observed

`[cell, [], []]` adds `[]` as elements; `[1x0 cell, {}]` raises a dimension error. Repro `repro/N17*`.

## COBRA trigger

buildOptProblemFromModel.m:162 (every optimizeCbModel and FVA).

Impact: most FBA/FVA tests.
