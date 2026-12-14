<!-- cobra-coverage-summary -->
### Coverage summary

Commit `68fc184`, the whole suite.

**Changed lines tested: 81.6%** (186 of 228 executable lines added or modified in `src/`).

Untested changed lines:
- `src/reconstruction/refinement/removeRxns.m`: 22 lines
- `src/analysis/persephone/additionalFunctions/interrogateWBmodelsQP.m`: 17 lines
- `src/dataIntegration/XomicsToModel/thermoKernel/thermoKernel.m`: 1 line
- `src/dataIntegration/transcriptomics/createTissueSpecificModel.m`: 1 line
- `src/reconstruction/modelGeneration/fluxConsistency/findSignedCyclicFluxConsistentSubset.m`: 1 line

**Project coverage (measured): 38.64% → 39.98% (+1.35 points)**

- existing lines newly covered by this run: 2229
- executable lines added: 228, of which tested: 186
- executable lines removed: 130, of which were covered: 57

Largest gains in covered lines:
- `src/analysis/wholeBody/PSCMToolbox/setConstraints/physiologicalConstraintsHMDBbased.m`: +391
- `src/base/solvers/cardOpt/sparseLP/optimizeCardinality.m`: +201
- `src/analysis/persephone/getMissingDietPersephone.m`: +157
- `src/analysis/FVA/fastFVA/fastFVA.m`: +155
- `src/dataIntegration/XomicsToModel/analysis/debugXomicsToModel.m`: +76
- and 58 more files

Largest losses in covered lines:
- `src/base/solvers/solveCobraQP.m`: -234
- `src/base/solvers/solveCobraLP.m`: -174
- `src/reconstruction/refinement/removeMetabolites.m`: -1

Baseline: the latest full run of `develop`, commit `7725dea` (2026-12-01), which measured 38.70%. "Before" is that run carried forward to the target branch as it is now.

Notes: lines of files without coverage data in this run that could not be counted: 1.
