# REQ-077: prebuilt MEX files linked against MATLAB's libmex/libmx/libeng cannot load (capability gap)

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-18). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-3 probes (known REQs worked around in overlay copies) on `runmat-4795e3602`; reproducers in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

## Observed

`TranslateSBML.mexa64` and `OutputSBML.mexa64` (libSBML) are built against MATLAB's libmex/libmx/libeng, so RunMat cannot load them. Options: a libmex/libmx compatibility shim in RunMat, or rebuilding libSBML's MEX against RunMat's MEX SDK (`runmat mex`).

## COBRA trigger

every .xml read/write: testReadSBML, testWriteSBML, testRestrictModelsToFields, testSbmlTestModelToMat, SBML legs of testReadWriteCbModel (about 16 test files).

Impact: about 16 tests.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
