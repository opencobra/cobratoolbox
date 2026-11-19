# REQ-045: parser and compile gaps

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo only where RunMat finds no approved spec covers it).
Found in the first full-suite probe (`results/runmat-testAll/probe-4f6e-full-j12`); still failing on `runmat-f043ad69f`. Reproducers (RunMat-observed; MATLAB results recorded on the COBRA side only, in `results/20261115-runmat-testall-optsolver/probe/rc/triage/matlab-results.txt`) under `results/20261115-runmat-testall-optsolver/probe/rc/triage/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox`.

`runmat check` rejects:
- `function out = ismatlab` (no parentheses) — `ismatlab.m`, `loadVMHDatabase.m`
- space-separated output list `[r c] = find(A)` — `verifyCobraProblem.m:60`
- `end` as a later element of a matrix in an index `x([1 end])` — `cobraSmooth.m:139`
- space-separated nested brackets `[[a;1] [1;a]]`, `[2 [1 x]]` — `idv2mdv.m:28`
- `methods` as a variable name — `constrainRxns.m:341`
- two-word command syntax `axis equal off` — `visualizePathwayInEpistasis.m:105`
- classdef constructor using its output object before assigning it (`o.setV(x)`, `obj@Node()`) → "local may be read before it is assigned" — `c6-parse-compile/compile/cls`; COBRA `TwoSidedBarrier.m:27`, `LiteralNode.m`, `FormulaParser.m`.
Not localized: compile errors in `buildOptProblemFromModel`, `entropicFluxBalanceAnalysis`, `processConcConstraints`, `conc2Rate`, `prepareEnzymeConstrainedEP`, `standardize_problem`.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
