# REQ-066: indexed assignment with a constant multi-element index and a call on the right-hand side requests numel(index) outputs from the call

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

## Observed

`x=zeros(1,3); x(1:2)=abs([-5 -6])` -> abs:TooManyOutputs; `m(1:2)=strrep(m(1:2),..)` -> CommaSeparatedListOutputShortage; `t(1:3)=v(1:3)` (v cell) -> FevalFunctionValueUnsupported; `x([1 3])=sort([5 4])` gives `[1 3 0 2 1]` SILENTLY. Works with a variable index or colon. Repro `results/20261115-runmat-testall-optsolver/probe/rc/layer3/io-solvers/repro/L3B-csl/c3,c9,c15,c17,c18,c19`.

## COBRA trigger

testReadWriteCbModel.m:30, testDeletionStudy.m:65, testCobraNormcdf.m:192; createModel.m:73, solveCobraEP.m:792, computeEcosystemLinkage.m:160 (~15 lines in 12 src files).

Impact: several; silent wrong data in one form.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
