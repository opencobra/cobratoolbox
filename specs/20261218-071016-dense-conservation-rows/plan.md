# Implementation Plan: Why the conservation basis has a few dense rows

**Branch**: `20261218-071016-dense-conservation-rows` | **Date**: 2026-12-18 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/20261218-071016-dense-conservation-rows/spec.md` (narrowed at Gate 1 to E. coli core and iDopaNeuroC)

## Summary

Read-only MATLAB analysis scripts in the feature folder test two explanations of the few dense vectors in the LUSOL conservation basis:
- **H1:** element and charge vectors force the dense directions.
- **H2:** the hubs are the unpivoted rows, and their rows of L fill in.

Both are tested on E. coli core and on the iDopaNeuroC consistent subset. The scripts also compute a dense-tail benchmark for feature 20261217-001148, as an exact result over extreme-ray sets plus valid bounds. A findings document reports each hypothesis as confirmed, partly confirmed or refuted, using the decision rules in research.md. A fourth script, added by the amendment of 2026-12-18 (User Story 4), seeds the non-negative greedy basis with the conserved element vectors through the existing `param.initialBasis` and compares it with the default greedy basis on 3 seeds (research R8). Nothing in `src/` or `test/` changes.

## Technical Context

**Language/Version**: MATLAB R2026a, COBRA Toolbox at `develop` 028c99502 (accurate LUSOL nullspace, feature 20261217-190153)

**Primary Dependencies**: `getNullSpace`, `nullSpaceOperator` (with `lusolOptions`), `computeElementalMatrix`, `findStoichConsistentSubset` (E. coli core only), LUSOL (`lusol_obj`), `lrs` (shipped in `binary/glnxa64/bin/lrs`), gurobi MILP through `solveCobraMILP`, `greedyExtremeRayBasis` with `param.initialBasis` (User Story 4)

**Storage**: input models read in place (`test/models/mat/ecoli_core_model.mat`; `~/drive/sbgCloud/projects/variationalKinetics/data/iDopaNeuro/iDopaNeuroC.mat`); run output to `results/` under the feature folder, kept out of git by `results/.gitignore` (`*`, except itself); expected outputs recorded as Markdown

**Testing**: each script prints `RESULT` lines; `*-expected.md` files record them; a script is accepted when its rerun reproduces the recorded lines

**Target Platform**: Linux (glnxa64), as LUSOL and lrs require

**Project Type**: exploration (analysis scripts plus findings)

**Performance Goals**: each model's analysis ≤ 5 min (the 6 greedy runs of User Story 4 included); the exact benchmark search ≤ 30 min per model (SC-004)

**Constraints**: read-only with respect to the toolbox; no change outside the feature folder (SC-005)

**Scale/Scope**:
- E. coli core: 72 × 95 before restriction;
- iDopaNeuroC consistent N: 1,244 × 1,710, left nullity 105.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- **Scientific code quality**: no formulation, solver interface or public function is changed. The scripts call `getNullSpace`, `nullSpaceOperator`, `computeElementalMatrix` and `solveCobraMILP` as documented.
- **Testing and reproducibility**: each script prints `RESULT` lines and has a recorded expected output (FR-011). The narrowest check is `analyseDenseRows('ecoli')`, under 1 min.
- **User experience and diagnostics**: output is gated by `printLevel` (default 1 prints the RESULT lines). Warnings stay visible.
- **Performance and numerical integrity**: residuals are always reported (basis residual, element conservation residual, span distances, MILP certificate residual). MILP results are labelled with gurobi's status and gap. A time limit ends a search with status "bound only" and never with a guessed result.
- **External-solver configuration audit**:
  - LUSOL: defaults (TPP, Ltol1 10, nzinit min(5e8, max(1e5, 5·nnz))) as on `develop`, plus the second rule TRP with Ltol1 1.5 (FR-008).
  - lrs: run on the H-representation of the cone {y ≥ 0, Nᵀy = 0}, with the shipped binary and default options.
  - gurobi MILP: FeasibilityTol 1e-9, IntFeasTol 1e-9, MIPGap 0, TimeLimit 1,800 s (research R5).
  - The representative instance is iDopaNeuroC's consistent N.
- **Dependency minimisation**:
  - lrs: free, shipped with the toolbox.
  - gurobi: proprietary. It is needed only for the exact benchmark MILP (R5), and no free solver in the toolbox reaches MIPGap 0 at this size in the time limit. The rest runs without it.
  - No `prepareTest` requirement applies, because no test is added.
- **Spec-driven scope control**: new files go only in `specs/20261218-071016-dense-conservation-rows/`. `src/`, `test/` and `external/` are read-only.
- **MATLAB coding standards**:
  - no `evalc`; warnings stay visible; every `catch` reports `ME.stack`;
  - optional inputs use `~exist(..,'var') || isempty(..)`, never `nargin`;
  - camelCase names; openCOBRA headers;
  - a diary for each long run is written to `results/`.
- **Parameter-setting fidelity**: N/A.
- **Alternative-runtime debt**: N/A.
- **Artifact placement**:
  - Scripts and findings are Spec Kit artifacts, so they live in `specs/<feature>/`, as the reproducibility scripts of features 20261217-190153 and 20261217-001148 do.
  - Run output (diaries, .mat) goes to `specs/<feature>/results/` and is not committed. Only the expected-output Markdown is committed.

Gate: PASS. No violation needs Complexity Tracking.

## Project Structure

### Documentation (this feature)

```text
specs/20261218-071016-dense-conservation-rows/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md, tasks.md
├── checklists/ (requirements.md, evidence.md)
├── human-loop.md, implementation-review.md
├── loadInternalNetwork.m          # N, formulas, charges by consistency Booleans (FR-001)
├── elementVectors.m               # element and charge vectors, exclusions (FR-002, FR-003)
├── analyseDenseRows.m             # basis, dense vectors, span distances, L rows, degrees, TRP (FR-004..FR-008)
├── denseTailBenchmark.m           # rays (lrs), MILP over rays, bounds (FR-010)
├── elementSeedGreedy.m            # greedy basis with and without the element seed (US4, FR-012; R8)
├── analyseDenseRows-expected.md, denseTailBenchmark-expected.md, elementSeedGreedy-expected.md
├── findings.md                    # per-hypothesis verdicts with numbers (FR-009, FR-010)
├── results/ (not committed)
└── agent-runs/<UTC>-<name>/implementation-receipt.md
```

### Source Code (repository root)

No source change. The functions read (not edited) are:
- `src/analysis/subspaces/nullspace/getNullSpace.m`
- `src/analysis/subspaces/nullspace/nullSpaceOperator.m`
- `src/reconstruction/modelGeneration/massBalance/computeElementalMatrix.m`
- `src/reconstruction/modelGeneration/stoichConsistency/findStoichConsistentSubset.m`
- `src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis.m` (User Story 4; called with `param.initialBasis`, not edited)

**Structure Decision**: exploration scripts in the feature folder, as in the two preceding features.

## Complexity Tracking

None.
