# REQ-069: `cellfun` with UniformOutput true rejects callbacks returning a 1x1 cell or 1x1 struct

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

## Observed.g. `regexp(...,'names')` callbacks give a 1x2 struct). RunMat: "callback must return scalar numeric..." (`arrayfun` works). Repros `results/20261115-runmat-testall-optsolver/probe/rc/layer3/io-solvers/repro/L3B-cellfunU/c2,c3`, `results/20261115-runmat-testall-optsolver/probe/rc/layer3/analysis/repro/L3C-cellfun-struct-uniform`.

## COBRA trigger

getDataBases.m (SBML read path, testGetDataBases, testParseCVTerms), parseMetNames.m:28/35/38 (10 src callers; findHiCarbonRxns); likely the verifyModel cellfun:UniformOutput errors.

Impact: many.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
