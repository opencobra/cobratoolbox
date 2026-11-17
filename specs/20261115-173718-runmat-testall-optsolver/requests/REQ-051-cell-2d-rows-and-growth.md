# REQ-051: 2-D cell arrays: `C(rows,:)` returns elements in the wrong order, and growing a cell row by row or column by column corrupts earlier entries — silently (N12, N9)

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-2 probe (known REQs worked around in overlay copies) on `runmat-933f65ef7`; reproducers under `results/20261115-runmat-testall-optsolver/probe/rc/layer2/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox` (`repro/<id>/main.m`; MATLAB R2026a results recorded on the COBRA side in `repro/matlab-results.txt`).

## Observed

Repro `repro/N12*` (c1, c2, c4), `repro/N9*` (c1, c4). Preallocated cells work.

## COBRA trigger

verifyModel.m:100; getMultiDimensionFields.m:19; getDefinedFieldProperties.m:184/195 (field-property table becomes garbage → verifyModel/readCbModel reject valid models); parseCobraVarargin `inputParamsToCells` (scrambles name/value pairs: gurobi received `optTol='feasTol'`).

Impact: every model load (silent wrong data).
