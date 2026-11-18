# REQ-073: indexing a variable with a comma-separated list `X(c{:})`, and the char `':'` as a subscript

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox` (MATLAB R2026a results kept on the COBRA side in each probe's `repro/matlab-results.txt`).

## Observed

`X(c{:})`, `x(varargin{:})` -> FevalFunctionValueUnsupported; `X(':', j)` -> UnsupportedIndexType. Repro `results/20261115-runmat-testall-optsolver/probe/rc/layer3/analysis/repro/L3C-csl-index`.

## COBRA trigger

generic idiom (`A(idx{:})`).

Impact: some.
