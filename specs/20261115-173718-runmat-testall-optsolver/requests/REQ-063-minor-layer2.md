# REQ-063: minor: `clear s.f` parse error (N2); persistent variables keyed by function name and slot, shared by a shadowing copy (N8); a path function cannot shadow a builtin such as `sparse` (N25)

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-2 probe (known REQs worked around in overlay copies) on `runmat-933f65ef7`; reproducers under `results/20261115-runmat-testall-optsolver/probe/rc/layer2/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox` (`repro/<id>/main.m`; MATLAB R2026a results recorded on the COBRA side in `repro/matlab-results.txt`).

## Observed

Repros `repro/N2*`, `repro/N8*`, `repro/N25*`.

## COBRA trigger

solveCobraMIQP.m:256 (N2); otherwise low impact.

Impact: few.
