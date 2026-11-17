# REQ-050: indexed assignment with a variable index into a 1x1 value, and creating a variable by indexed assignment (N5, N7)

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-2 probe (known REQs worked around in overlay copies) on `runmat-933f65ef7`; reproducers under `results/20261115-runmat-testall-optsolver/probe/rc/layer2/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox` (`repro/<id>/main.m`; MATLAB R2026a results recorded on the COBRA side in `repro/matlab-results.txt`).

## Observed

`x=5; i=1; x(i)=2`, `x(mask)=v`, `res1(~isfinite(res1))=0` → SliceNonTensor / ScalarIndexRequired (literal indices work). Creating by index: `z{1}=3`, `q(1).a=3`, `i=1; x(i)=3`, `clear g; g{1}=...`. Repro `repro/N5*`, `repro/N7*`.

## COBRA trigger

`solveOptSolverProblem.m:63-64` `rowLower(isL)=-Inf` on the 1-row validation LP (blocks changeCobraSolver validation); solveCobraLP `s(csense=='E')=0`; countUnique.m:21; deleteModelGenes.m:43. ≈93 src files.

Impact: blocks solver selection; many.
