# REQ-054: `regexprep`, and `regexp(...,'split'/'match')`, on a cell input return cells of string scalars instead of char (N18)

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-2 probe (known REQs worked around in overlay copies) on `runmat-933f65ef7`; reproducers under `results/20261115-runmat-testall-optsolver/probe/rc/layer2/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox` (`repro/<id>/main.m`; MATLAB R2026a results recorded on the COBRA side in `repro/matlab-results.txt`).

## Observed

Repro `repro/N18*`. `ismember`/`intersect` then fail.

## COBRA trigger

deleteModelGenes.m:66; findRxnsFromGenes.m:69-76. 260 src files use regexprep.

Impact: many.
