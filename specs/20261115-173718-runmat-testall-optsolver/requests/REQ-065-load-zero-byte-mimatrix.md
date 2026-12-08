# REQ-065: `load` fails on MAT v5 files containing a zero-byte miMATRIX element (how older MATLAB writes `[]` inside a cell)

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

## Observed

`load:Io: failed to read MAT element header: failed to fill whole buffer`. Repro `results/20261115-runmat-testall-optsolver/probe/rc/layer3/io-solvers/repro/L3B-loadmat/c5` (hand-made 2-element cell), `c1` (an AGORA model). A scan flagged 96 of 179 v5 .mat files in COBRA.models and test/ (may over-count): Recon3DModel_301, Recon3D_301, Recon1/2, iJO1366, iDopaNeuroC, AntCore, all AGORA models, testMultiSpeciesModelling data, testpFBAData, testUnionCell.

## COBRA trigger

every test loading those models via getDistributedModel/readCbModel

Impact: many model tests.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
