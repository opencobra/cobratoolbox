# REQ-083: `rng('default')` / `rng(seed)` do not reproduce MATLAB's random streams

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (toolboxFree/tools; MATLAB results still to be observed by the spec repo) (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox` (MATLAB R2026a results kept on the COBRA side in each probe's `repro/matlab-results.txt`).

## Observed

After `rng('default')`, RunMat `rand(1,3)` = 0.0973 0.9093 0.8496 and `randn(1,3)` = 1.8179 -1.1645 0.3895; MATLAB's documented defaults are 0.8147 0.9058 0.1270 and 0.5377 1.8339 -2.2588 (Mersenne Twister, seed 0). Repro `results/20261115-runmat-testall-optsolver/probe/rc/layer3/toolsfree/repro/L3-rng-default-stream`.

## COBRA trigger

about 18 test files call rng('default')/rng(0) and compare reference numbers (testCobraKsdensity fails silently).

Impact: about 18 tests (silent).
