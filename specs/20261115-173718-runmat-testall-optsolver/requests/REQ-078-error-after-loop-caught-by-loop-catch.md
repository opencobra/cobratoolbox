# REQ-078: an error raised after a loop that contains try/catch is caught by the loop's catch and the loop resumes (runaway loop; errors swallowed)

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (toolboxFree/tools; MATLAB results still to be observed by the spec repo) (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

## Observed

Repro `results/20261115-runmat-testall-optsolver/probe/rc/layer3/toolsfree/repro/L3-stale-try-handler`: the loop's catch runs 18 times for an error raised after the loop. Expected: the error propagates and the loop's catch never runs. Without the loop RunMat is correct.

## COBRA trigger

generateSystemConfigReport.m (loop 103-110, then hyperlink at 131 errors): the function re-runs its tail endlessly and grows COBRAconfigReport.log past 45 MB (testGenerateSystemConfigReport hits the time limit). Any function with try/catch inside a loop followed by a later error — common in COBRA solver and IO loops.

Impact: severe: silent error swallowing or hangs.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
