# REQ-082: `eps(x)` with an argument is undefined (`eps` alone works)

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (toolboxFree/tools; MATLAB results still to be observed by the spec repo) (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

## Observed

Repro `results/20261115-runmat-testall-optsolver/probe/rc/layer3/toolsfree/repro/eps-arg`.

## COBRA trigger

cobraCmdscale.m:69, cobraPca.m:132, cobraRegress.m:109, FitGauss1, Fitglm, Clustergram.

Impact: several.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
