# REQ-049: a variable read in a branch where it is never assigned stops the whole function compiling (N1)

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-2 probe (known REQs worked around in overlay copies) on `runmat-933f65ef7`; reproducers under `results/20261115-runmat-testall-optsolver/probe/rc/layer2/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox` (`repro/<id>/main.m`; MATLAB R2026a results recorded on the COBRA side in `repro/matlab-results.txt`).

## Observed

`if 0, disp(method), end` where `method` is assigned only in other `case`s → "local may be read before it is assigned" at compile time. Repro `repro/N1-unassigned-in-other-branch/A`–`C`. MATLAB only errors if the line runs.

## COBRA trigger

`solveCobraLP.m:1239`; through REQ-039(b) it breaks every function in src/base/solvers, and the error names buildOptProblemFromModel.m. Explains REQ-045's unlocalized compile errors.

Impact: nearly all solver tests; blocks solver selection.
