# REQ-074: warning text formatting and `newline` class

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

## Observed

`warning(fmt,args)` keeps `\n` as two characters; `warning('100% sure')` (one argument) raises a sprintf error; `newline` returns string. Repro `results/20261115-runmat-testall-optsolver/probe/rc/layer3/analysis/repro/L3C-lastwarn`.

## COBRA trigger

findMetsFromRxns.m:41 (testFindMetsFromRxns checks `lastwarn`); 65 test files check lastwarn; 29 warnings with `\n` in src.

Impact: many lastwarn checks.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
