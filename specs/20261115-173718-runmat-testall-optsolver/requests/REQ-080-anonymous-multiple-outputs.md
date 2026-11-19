# REQ-080: an anonymous function asked for more than one output

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (toolboxFree/tools; MATLAB results still to be observed by the spec repo) (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

## Observed

`f=@(x) deal(x,2*x); [a,b]=f(1)` -> deal narginNargoutMismatch; `f=@(x) max(x); [m,i]=f(v)` and `@(x) twoOut(x)` -> "anonymous#N expected 1 outputs, got 2". Expected: nargout passes through. Repro `results/20261115-runmat-testall-optsolver/probe/rc/layer3/toolsfree/repro/L3-anon-multi-output`.

## COBRA trigger

cobraFminunc.m:193 `[f,g,H] = fun(x)` and every objective-with-gradient handle (testCobraFminunc; optimisation tests).

Impact: optimisation tests.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
