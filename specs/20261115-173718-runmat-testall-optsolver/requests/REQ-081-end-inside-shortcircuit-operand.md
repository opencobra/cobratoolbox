# REQ-081: `c{end}` inside an operand of && or || fails ("invalid MIR expression region"); compile error in a script

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (toolboxFree/tools; MATLAB results still to be observed by the spec repo) (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

## Observed

`c{numel(c)}`, `x(end)` and `|` work. Repro `results/20261115-runmat-testall-optsolver/probe/rc/layer3/toolsfree/repro/L3-end-in-shortcircuit`.

## COBRA trigger

cobraNormcdf.m:100 (Ranksum, Normcdf, Norminv), translateMetagenome2AGORA.m.

Impact: statistics tests.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
