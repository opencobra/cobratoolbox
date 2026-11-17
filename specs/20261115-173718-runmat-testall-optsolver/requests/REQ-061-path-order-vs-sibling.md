# REQ-061: a function in the caller's folder is chosen over an earlier path entry of the same name (N15); MATLAB follows path order

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-2 probe (known REQs worked around in overlay copies) on `runmat-933f65ef7`; reproducers under `results/20261115-runmat-testall-optsolver/probe/rc/layer2/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox` (`repro/<id>/main.m`; MATLAB R2026a results recorded on the COBRA side in `repro/matlab-results.txt`).

## Observed

Repro `repro/N15*`. Related to REQ-039(a).

## COBRA trigger

23 duplicated COBRA function names; defeats shadowing.

Impact: some.
