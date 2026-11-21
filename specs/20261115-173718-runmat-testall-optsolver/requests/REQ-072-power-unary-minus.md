# REQ-072: `a^-b` (unary minus after ^ or .^) does not parse

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

## Observed

`10^-p`, `a^-b`, `2.^-[1 2]` -> "unexpected token: Minus". Repro `results/20261115-runmat-testall-optsolver/probe/rc/layer3/analysis/repro/L3C-pow-unary-minus`.

## COBRA trigger

calcdGHT.m:132 (+127 lines), testDGfzeroGroupContToBiochemical (`log(10^-7.2)`); 18 src files, 3 test files.

Impact: thermodynamics tests.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
