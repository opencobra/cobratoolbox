# REQ-060: two comma-separated-list expansions in one argument list or cell literal, the first empty → "captured sequence stack windows overlap" (N19)

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-2 probe (known REQs worked around in overlay copies) on `runmat-933f65ef7`; reproducers under `results/20261115-runmat-testall-optsolver/probe/rc/layer2/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox` (`repro/<id>/main.m`; MATLAB R2026a results recorded on the COBRA side in `repro/matlab-results.txt`).

## Observed

`p.parse(o{:}, f{:})` with `o={}`. Repro `repro/N19*`.

## COBRA trigger

parseCobraVarargin.m:187 (FVA, findBlockedIrrRxns). ≈6 files.

Impact: FVA and others.
