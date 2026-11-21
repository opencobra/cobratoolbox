# REQ-021: Project mode stops on any unparsable file; 87 toolbox files do not parse

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through this repository's own process and constitution.

## Why

The COBRA Toolbox will use a RunMat project manifest (`runmat.toml` at its repository root, source roots for the
toolbox) so that RunMat indexes and compiles its ~2400 files ahead of time instead of resolving every call through a
~1000-folder search path (see REQ-020). Two things stop that.

## 1. Composition fails on the first file that does not parse

With a manifest whose roots contain one unparsable file, every `runmat run` in the project fails:
`RunMat:ProjectComposition`, "project composition failed: failed to parse graph-declared source <file>: Syntax error
at position 0: expected ']'". Static diagnostics (`RM-TYPE-*`, `RM-MIR*`) do not stop composition; parse errors do.
MATLAB only reports a syntax error when the file is called.

**Requested**: a file that does not parse is reported and left out of the index; the error is raised only if that
file is called (or the function is looked up).

## 2. 87 of 2444 toolbox files do not parse

`runmat check` (consolidated build `feature/consolidated-cobra-repairs`) on every `.m` file under COBRA's `src/` and
`test/`: 87 report `RunMat:ParseError`. Every one is reported at line 1, column 1, so the location is not usable
(a diagnostics defect in itself). By message:

| Files | First parse error |
|---|---|
| 23 | expected ']' |
| 12 | Unexpected adjacency: interpret as function call? Use parentheses (e.g., foo(b(1))). |
| 7 | expected identifier |
| 7 | expected '(' |
| 5 | unexpected token: Minus |
| 4 | unexpected token: Newline |
| 2 | 'format' command syntax accepts only one argument |
| 2 | expected ']' to close matrix literal |
| 2 | unexpected token: Methods |
| 2 | unexpected token: Newline; found ` |
| 1 | expected ')' to close parentheses |
| 1 | 'axis' command syntax accepts only one argument |
| 1 | Syntax error at position 4094: unexpected token: Minus (found: '-') |
| 1 | Syntax error at position 1732: expected member name after '.' (found: 'function') (expected: identifier) |
| 1 | expected ']'; found `sizes` |
| 1 | unexpected token: And; found `&` |
| 1 | unexpected token: Semicolon |
| 1 | Unexpected adjacency: interpret as function call? Use parentheses (e.g., foo(b(1))).; found `variable` |
| 1 | expected 'end' |
| 1 | expected ']'; found `RxnClasses` |
| 1 | expected ']'; found `parsedGPR` |
| 1 | expected member name after '.'; expected identifier; found `function` |
| 1 | expected ']'; found `gr` |
| 1 | Invalid token: '!'; found `!` |
| 1 | expected ']'; found `numDiff` |
| 1 | unexpected token: Properties |
| 1 | expected ']'; found `;` |
| 1 | unexpected token: Methods; found `methods` |
| 1 | unexpected token: Minus; found `-` |
| 1 | unexpected token: Properties; found `properties` |
| 1 | expected ']'; found `ListResults` |

Constructs seen among them include command syntax with more than one argument (`format long g`, `axis equal tight`),
`!` shell escape, `properties` / `methods` blocks in classdef files, and member names after `.` that are keywords.

**Requested**: parse these as MATLAB does (route any construct that needs a specification through your process), and
report parse errors at their real location.

## Acceptance

A manifest with roots `src` and `test` composes, and `runmat check` reports no parse errors on these files.

## Files

| File | First parse error |
|---|---|
| `src/analysis/igemRNA/IgemRNA.m` | expected identifier |
| `src/analysis/multiSpecies/microbiomeModelingToolbox/mgPipe/updateTaxonomyInfoAGORA.m` | expected '(' |
| `src/analysis/nutritionAlgorithm/nutritionAlgorithm.m` | unexpected token: Minus |
| `src/analysis/persephone/additionalFunctions/generatePanAGORA2database.m` | expected identifier |
| `src/analysis/relaxedFBA/relaxFBA_cappedL1.m` | expected ')' to close parentheses |
| `src/analysis/rumba/rumba.m` | expected ']' |
| `src/analysis/sampling/BarrierRound/CMatrix/CMatrix.m` | expected identifier |
| `src/analysis/sampling/BarrierRound/CMatrix/include/ddouble.m` | expected identifier |
| `src/analysis/sampling/BarrierRound/CMatrix/include/qdouble.m` | expected identifier |
| `src/analysis/thermo/groupContribution/assignThermoToModel.m` | unexpected token: Minus |
| `src/analysis/thermo/reactantContribution/calcdGHT.m` | unexpected token: Minus |
| `src/analysis/thermo/thermoDirectionality/dGfzeroGroupContToBiochemical.m` | unexpected token: Minus |
| `src/analysis/topology/FR/combinatorialDependentRows.m` | Unexpected adjacency: interpret as function call? Use parentheses (e.g., foo(b(1))). |
| `src/analysis/topology/FR/rowRankSufficientFR.m` | expected ']' |
| `src/analysis/topology/FR/testBP.m` | expected ']'; found `sizes` |
| `src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m` | expected identifier |
| `src/analysis/wholeBody/Nutrition_Modelling_Toolbox/createUSDAdatabase.m` | expected ']' to close matrix literal |
| `src/analysis/wholeBody/PSCMToolbox/getStatsOrganComp.m` | expected ']' |
| `src/analysis/wholeBody/PSCMToolbox/runIEM_HH.m` | unexpected token: Newline; found ` |
| `src/base/io/utilities/model2xls.m` | expected ']' |
| `src/base/io/utilities/writeSBML.m` | expected ']' |
| `src/base/io/writeLPProblem.m` | expected ']' |
| `src/base/solvers/cardOpt/sparseLP/old/optimizeCardinalityOld.m` | unexpected token: Newline |
| `src/base/solvers/cardOpt/sparseLP/old/optimizeCardinality_old.m` | unexpected token: Newline |
| `src/base/solvers/gams/getAvailableGAMSSolvers.m` | expected '(' |
| `src/base/solvers/solveCobraMIQP.m` | Unexpected adjacency: interpret as function call? Use parentheses (e.g., foo(b(1))). |
| `src/base/solvers/verifyCobraProblem.m` | expected ']' |
| `src/base/utilities/toolboxFree/cobraSmooth.m` | expected ']' to close matrix literal |
| `src/dataIntegration/XomicsToModel/XomicsToModel.m` | 'format' command syntax accepts only one argument |
| `src/dataIntegration/XomicsToModel/analysis/debugXomicsToModel.m` | 'format' command syntax accepts only one argument |
| `src/dataIntegration/XomicsToModel/metabolomics/constrainRxns.m` | unexpected token: Methods |
| `src/dataIntegration/XomicsToModel/oneRxnPerActiveGene/createDummyModel.m` | expected 'end' |
| `src/dataIntegration/chemoInformatics/checkChemoinformaticDependencies.m` | expected '(' |
| `src/dataIntegration/chemoInformatics/metabolites/obtainMetStructures.m` | expected ']' |
| `src/dataIntegration/chemoInformatics/molecularWeight/basicPhysicochemicalData/parse_Atomic_Weights_and_Isotopic_Compositions_for_All_Elements.m` | expected '(' |
| `src/dataIntegration/chemoInformatics/reactions/obtainAtomMappingsRDT.m` | expected ']' |
| `src/dataIntegration/fluxomics/c13solver/idv2mdv.m` | expected ']' |
| `src/dataIntegration/fluxomics/defineLinearConstraints.m` | expected ']' |
| `src/dataIntegration/metaboAnnotator/connect2resources/retrievePotHitsHMDB.m` | unexpected token: Newline |
| `src/dataIntegration/metabotools/setQuantConstraints.m` | unexpected token: Newline |
| `src/dataIntegration/metabotools/summarizeSamplingResults.m` | expected ']' |
| `src/dataIntegration/transcriptomics/FASTCORE/LP10cvx.m` | Unexpected adjacency: interpret as function call? Use parentheses (e.g., foo(b(1))). |
| `src/dataIntegration/transcriptomics/FASTCORE/LP3cvx.m` | Unexpected adjacency: interpret as function call? Use parentheses (e.g., foo(b(1))). |
| `src/dataIntegration/transcriptomics/FASTCORE/LP7cvx.m` | Unexpected adjacency: interpret as function call? Use parentheses (e.g., foo(b(1))). |
| `src/dataIntegration/transcriptomics/FASTCORE/LP7cvx2.m` | Unexpected adjacency: interpret as function call? Use parentheses (e.g., foo(b(1))). |
| `src/dataIntegration/transcriptomics/FASTCORE/tmplp7cvx.m` | Unexpected adjacency: interpret as function call? Use parentheses (e.g., foo(b(1))). |
| `src/dataIntegration/transcriptomics/FASTCORE/tmplp8cvx.m` | Unexpected adjacency: interpret as function call? Use parentheses (e.g., foo(b(1))).; found `variable` |
| `src/design/GDLS.m` | expected ']' |
| `src/design/TrimGdel/GRPRchecker.m` | expected ']' |
| `src/design/TrimGdel/TrimGdel.m` | expected ']' |
| `src/design/TrimGdel/gDel_minRN.m` | expected ']' |
| `src/design/TrimGdel/geneReactionMILP.m` | Syntax error at position 1732: expected member name after '.' (found: 'function') (expected: identifier) |
| `src/design/TrimGdel/readGeneRules.m` | expected identifier |
| `src/design/optEnvelope/sequentialOEReinserts.m` | Syntax error at position 4094: unexpected token: Minus (found: '-') |
| `src/design/optForce/optForce.m` | expected ']' |
| `src/design/optForceGAMS/optForceWithGAMS.m` | unexpected token: Minus |
| `src/design/theoretMaxProd.m` | expected ']' |
| `src/reconstruction/comparison/modelBorgifier/ismatlab.m` | expected '(' |
| `src/reconstruction/demeter/src/integration/loadVMHDatabase.m` | expected '(' |
| `src/reconstruction/demeter/suite/tests/testInputFiles.m` | expected '(' |
| `src/reconstruction/fastGapFill/AuxillaryFiles/generateSUXComp.m` | unexpected token: Semicolon |
| `src/reconstruction/modelGeneration/stoichConsistency/checkStoichiometricConsistency.m` | Unexpected adjacency: interpret as function call? Use parentheses (e.g., foo(b(1))). |
| `src/reconstruction/rBioNet/ReactionChecks.m` | expected ']' |
| `src/reconstruction/rBioNet/ReactionEq.m` | expected ']' |
| `src/reconstruction/refinement/GPRLogic/Node.m` | unexpected token: And; found `&` |
| `src/reconstruction/refinement/changeRxnMets.m` | expected ']' |
| `src/visualization/SAMMIM/expa.m` | expected ']' |
| `src/visualization/createMetIntrcNetwork/createMetIntrcNetwork.m` | Unexpected adjacency: interpret as function call? Use parentheses (e.g., foo(b(1))). |
| `src/visualization/createMetIntrcNetwork/hit_node.m` | Unexpected adjacency: interpret as function call? Use parentheses (e.g., foo(b(1))). |
| `src/visualization/visualizeEpistasis/visualizePathwayInEpistasis.m` | 'axis' command syntax accepts only one argument |
| `test/tutorialDerived/analysis/FBA_variants/tutorial_FBA_variants.m` | expected ']'; found `RxnClasses` |
| `test/tutorialDerived/base/initialize/tutorial_initialize.m` | Unexpected adjacency: interpret as function call? Use parentheses (e.g., foo(b(1))). |
| `test/tutorialDerived/base/initializeAndVerify/tutorial_initializeAndVerify.m` | Unexpected adjacency: interpret as function call? Use parentheses (e.g., foo(b(1))). |
| `test/tutorialDerived/dataIntegration/extractionTranscriptomic/tutorial_extractionTranscriptomic.m` | expected ']'; found `parsedGPR` |
| `test/tutorialDerived/design/TrimGdel/tutorial_TrimGdel.m` | expected ']'; found `gr` |
| `test/tutorialDerived/reconstruction/ecoliCoreModel/part1/tutorial_ecoliCoreModel_part1.m` | expected ']'; found `ListResults` |
| `test/tutorialDerived/reconstruction/fastGapFill/tutorial_fastGapFill.m` | unexpected token: Newline; found ` |
| `test/tutorialDerived/visualization/EFMviz/tutorial_Efmviz_recon.m` | Invalid token: '!'; found `!` |
| `test/verifiedTests/analysis/testThermo/testAddLoopLawConstraints.m` | unexpected token: Methods; found `methods` |
| `test/verifiedTests/analysis/testThermo/testDGfzeroGroupContToBiochemical.m` | unexpected token: Minus; found `-` |
| `test/verifiedTests/analysis/testpFBA/testpFBA.m` | expected ']' |
| `test/verifiedTests/base/testIO/testWriteSBML.m` | expected ']'; found `numDiff` |
| `test/verifiedTests/base/testToolboxFree/testCobraCorr.m` | expected ']'; found `;` |
| `test/verifiedTests/base/testToolboxFree/testCobraGeneralizedLinearModel.m` | unexpected token: Properties |
| `test/verifiedTests/design/testTrimGdel/testGeneReactionMILP.m` | expected member name after '.'; expected identifier; found `function` |
| `test/verifiedTests/reconstruction/testMaxCardConservationVector/testMaxCardConservationVector.m` | unexpected token: Methods |
| `test/verifiedTests/reconstruction/testModelGeneration/testCheckPresentFields.m` | unexpected token: Properties; found `properties` |
