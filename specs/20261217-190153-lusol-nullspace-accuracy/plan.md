# Implementation Plan: Accurate LUSOL nullspace

**Branch**: `20261216-143300-certified-zero-flux` (shared; no branch of its own) | **Date**: 2026-12-17 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/20261217-190153-lusol-nullspace-accuracy/spec.md`

## Summary

`nullSpaceOperator` starts LUSOL with zero initial storage, and on Harvey's N' this silently corrupts one column of the nullspace basis. The fix:
- gives LUSOL a storage that scales with the matrix;
- makes `getNullSpace` measure the per-column relative residual, retry (more storage, then rook pivoting) when it exceeds a tolerance, and warn or error if it still does;
- returns the residual as a new third output;
- applies the same storage rule in `getRankLUSOL`.

The Harvey checks are documented reproducibility scripts in this feature folder.

## Technical Context

**Language/Version**: MATLAB R2026a (COBRA Toolbox)

**Primary Dependencies**: LUSOL 64-bit MATLAB interface `lusol_obj` (external, read-only, `external/` / installed path); `gmscale` (scaling, existing)

**Storage**: N/A

**Testing**: `matlab.unittest`-free COBRA script tests under `test/verifiedTests/`, run with `runTests`/MATLAB MCP; documented reproducibility scripts for Harvey (data outside the repo)

**Target Platform**: glnxa64 and maci64 LUSOL path; Windows path unchanged apart from the residual report

**Project Type**: library (toolbox functions)

**Performance Goals**: default call ≤ 1.5 × current time on the test models (SC-006); Harvey default call a few seconds (3.5 s measured with nzinit 1e8)

**Constraints**: storage rule `nzinit = min(5e8, max(1e5, 5·nnz(A)))` (revised during implementation from `max(1e7, 20·nnz(A))`, which broke SC-006 on small matrices: research R7; 5e8 nonzeros ≈ 6 GB of LUSOL arrays at 12 bytes each; Harvey exact from 5·nnz = 1.4e6); retry storage ×10 under the same cap; outputs 1–2 unchanged

**Scale/Scope**: 2 source files edited (`getNullSpace.m`, `nullSpaceOperator.m`), 1 source file storage-only (`getRankLUSOL.m`), 1 new test, 2 reproducibility scripts

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- **Scientific code quality**: touches the numerical-linear-algebra boundary (LUSOL factorisation → nullspace basis). Callers in `src/` (entropicFluxBalanceAnalysis, fourFundamentalSubpaces, detMinSpan, findCyclicRxns, checkNullspaceBasis, greedyExtremeRayBasis, findFluxConsistentSubset, findSignedCyclicFluxConsistentSubset) keep the same two-output contract. PASS.
- **Testing and reproducibility**: new `test/verifiedTests/analysis/testNullspace/testGetNullSpace.m` (residual output, retry path, warning and error modes, storage override reproduces/repairs where feasible); existing testNullspace, testNullspaceLUSOLapply2Modes, testNullSpaceOperator, testNullSpaceOperatorApply, testGetRankLUSOL, testCheckNullspaceBasis, testNullspaceAccuracyTarget, testGreedyExtremeRayBasis must pass unchanged. Harvey: `reproduceHarveyNullspace.m` and `reproduceHarveyGreedy.m` in this folder with expected output (Principle III documented check; data is outside the repo). PASS.
- **User experience and diagnostics**: residual returned as output 3; printed at printLevel > 0 as now; a warning with identifier `getNullSpace:inaccurate` (or an error with the same identifier when `param.onInaccurate = 'error'`) names the residual and tolerance; retries reported at printLevel > 0. PASS.
- **Performance and numerical integrity**: solution quality governs: the residual check is always on (default tolerance 1e-9 relative); it cannot be turned off, only loosened. The check is one sparse product S·Z (cheap next to the factorisation). Storage cap bounds memory. PASS.
- **External-solver configuration audit**: LUSOL `luset` surface (installed `lusol_obj.luset`): `nzinit` 0 (default) → mismatched to large sparse matrices with heavy fill (Harvey: 78,381 × 57,983, 2e5 nnz in N); overridden by the storage rule. `pivot` TPP, `Ltol1` 10 kept for accurate cases (FR-005); TRP with `Ltol1` 1.5 only as the second retry (rank-revealing; 17 s on Harvey, exact). `Utol1/2` eps^0.67, `small` eps^0.8 kept. Representative instance: Harvey consistent N' (findings of feature 20261217-001148, `lusolBasisAccuracy.m`). PASS.
- **Dependency minimisation**: LUSOL (free, already required by these functions, installed by initCobraToolbox). Tests use `prepareTest('needsUnix', true)` as testNullspace does, because the LUSOL path is Unix-only. No paid toolbox. PASS.
- **Spec-driven scope control**: edit `src/analysis/subspaces/nullspace/getNullSpace.m`, `src/analysis/subspaces/nullspace/nullSpaceOperator.m`, `src/analysis/subspaces/rank/getRankLUSOL.m` (storage line only); add `test/verifiedTests/analysis/testNullspace/testGetNullSpace.m`. Read-only: LUSOL interface, `greedyExtremeRayBasis.m` and all other callers, `nullSpaceOperatorApply.m`. No new dependency. PASS.
- **MATLAB coding standards**: no `evalc`; the warning is a real `warning(id, ...)` visible at every printLevel; no try/catch swallowing (retries are by residual, not by catching); optional inputs by `exist(...,'var')`/`isfield`, not `nargin`; headers updated with the new input/output and provenance (VII-E). PASS.
- **Parameter-setting fidelity**: N/A (no ported or literate output).
- **Alternative-runtime debt**: N/A.
- **Artifact placement**: new test beside its siblings in `test/verifiedTests/analysis/testNullspace/`; reproducibility scripts and their expected output in this feature folder (`specs/.../`); run output to the session scratchpad, not the repo. PASS.

Post-design re-check (after Phase 1): unchanged, PASS.

## Project Structure

### Documentation (this feature)

```text
specs/20261217-190153-lusol-nullspace-accuracy/
├── spec.md
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/getNullSpace.md
├── checklists/{requirements.md, numerics.md}
├── human-loop.md
├── reproduceHarveyNullspace.m      # documented reproducibility check (SC-001, SC-006)
├── reproduceHarveyGreedy.m         # documented reproducibility check (SC-005)
└── tasks.md                        # /speckit-tasks
```

### Source Code (repository root)

```text
src/analysis/subspaces/nullspace/
├── getNullSpace.m          # residual, retries, warning/error, 3rd output, param input
└── nullSpaceOperator.m     # storage rule; optional options input for retries
src/analysis/subspaces/rank/
└── getRankLUSOL.m          # storage rule only
test/verifiedTests/analysis/testNullspace/
└── testGetNullSpace.m      # new
```

**Structure Decision**: the retry loop lives in `getNullSpace` (the entry point callers use); `nullSpaceOperator` takes an optional fourth input, a LUSOL options structure, so the retries can pass storage and pivoting without duplicating the factorisation code. Its existing three-input calls are unchanged apart from the storage rule.

## Amendment 2026-12-17: US5 (defects and test speed)

- `nullSpaceOperator`: `else` branch of `if scale`: `A = S; Cinv = speye(n);` (the operator then gives Z = P'·L⁻ᵀ·[0; I]). 32-bit branch: `r = options.Rank`. Drop unused `iprint`, `C`, `R`, `t = toc` (print `toc` only when printLevel > 0).
- `getRankLUSOL`: keep `nonzeroColumns = find(~bool)`; after either factorisation path, `q = [nonzeroColumns(q); find(bool)]` (column vector), replacing the padding `q = [q; ind(bool)]`; drop unused `[mlt, nlt]` and the unused `L0()`/`U()` extractions (cheaper); fallback `lu` outputs `[~, ~, p, q]`.
- Tests: `testNullSpaceOperator` (Tier 1, hand-built matrices: scale 0 and 1 rank and S·W = 0, `lusolOptions` pass-through); `testGetRankLUSOL` (the two matrices of the defect entry plus one without zero columns, rank and q checks); `testGetNullSpace` cases (b) and (c) move to the E. coli core S (residual 5.8e-16, so `tol = 0` still forces every attempt; E. coli S' has residual 0 and would not), measured 0.12 s instead of 8.6 s each.
- `test/known-defects.md`: remove the two entries (summary rows 236–237 and the details sections).
- Files allowed (in addition): `test/verifiedTests/analysis/testSubspaces/testNullSpaceOperator.m`, `test/verifiedTests/analysis/testRank/testGetRankLUSOL.m`, `test/known-defects.md`.

## Complexity Tracking

No constitution violations.
