# REQ-070: `max`/`min` do not skip NaN (silent)

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox` (MATLAB R2026a results kept on the COBRA side in each probe's `repro/matlab-results.txt`).

## Observed

`max([1 NaN 3])` = NaN (MATLAB 3); `max([1 NaN;NaN 2])` = [NaN NaN] (MATLAB [1 2]); `max([NaN 1],0)` = [NaN 1] (MATLAB [0 1]). Repro `results/20261115-runmat-testall-optsolver/probe/rc/layer3/analysis/repro/L3C-max-nan`.

## COBRA trigger

maxstar.m (testMaxstar gives NaN vs 3.7412454); any max/min over data with NaN.

Impact: silent wrong data, wide.
