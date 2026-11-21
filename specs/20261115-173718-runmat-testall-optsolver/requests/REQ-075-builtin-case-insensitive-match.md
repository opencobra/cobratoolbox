# REQ-075: a builtin is matched case-insensitively ahead of a path function of different case

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

## Observed

user `setField.m`, `getField.m`, `Sum.m`: `setField(1,2)` calls builtin `setfield`; `Sum(1)` returns 1.. Repro `results/20261115-runmat-testall-optsolver/probe/rc/layer3/analysis/repro/L3C-case-builtin`.

## COBRA trigger

BarrierRound/utils/setField.m, getField.m (testSetField, testGetField, the BarrierRound sampler).

Impact: sampler tests.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
