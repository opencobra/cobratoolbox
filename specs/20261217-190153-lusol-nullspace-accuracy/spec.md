# Feature Specification: Accurate LUSOL nullspace

**Feature Branch**: `20261216-143300-certified-zero-flux` (no branch of its own: maintainer, 2026-12-17, as for feature 20261217-001148)

**Created**: 2026-12-17

**Status**: Draft

**Input**: User description: "Speckit human loop auto fix the nullspace computation. Rerun greedy extreme ray basis." Full problem statement: getNullSpace / nullSpaceOperator return an inaccurate nullspace basis on large models, silently.

## Background

Evidence: `specs/20261217-001148-sparse-conservation-completion/exploration/findings.md`, section "getNullSpace returns a corrupt column on Harvey"; script `lusolBasisAccuracy.m` in the same folder.

- On 64-bit Linux and macOS, the nullspace operator factorises the scaled matrix with LUSOL using LUSOL's default options. The default initial storage is zero (`nzinit = 0`).
- On Harvey's stoichiometrically consistent N' (78,381 × 57,983; N = S(SConsistentMetBool, SConsistentRxnBool) of the 098 base model):
  - the factorisation reports the expected status (singular) and the expected rank, 55,765;
  - but column 1 of the returned basis is wrong: 29,548 nonzeros, 43 violated constraints, relative residual 0.1;
  - the other 2,217 columns are exact;
  - nothing warns.
- With initial storage of 1e7 or 1e8, all else default, every column is exact (max relative residual 1.4e-14).
- The nullspace function computes the residual but only prints it when asked to print, and never acts on it.
- The greedy extreme-ray basis takes its linear basis from this function. On Harvey that basis had a residual of 85, the likely cause of the greedy's silent fallback that skips its sparse completion (`pooledFellBack`).
- With a scratch shadow copy of the operator that sets initial storage to 1e7, the nullspace of Harvey's N' has max |N'Z| = 4.05e-14 (confirmation of the greedy outcome in progress, recorded in the feature 20261217-001148 findings).
- Callers of the nullspace function or operator in `src/`: entropicFluxBalanceAnalysis, fourFundamentalSubpaces, detMinSpan, findCyclicRxns, checkNullspaceBasis, greedyExtremeRayBasis, findFluxConsistentSubset, findSignedCyclicFluxConsistentSubset.
- The same default-storage pattern is in the LUSOL rank function (getRankLUSOL), which factorises with no options.

## Clarifications

### Session 2026-12-17

Auto mode (maintainer): recommended options taken for non-blocking questions.

- Q: How does a caller set the tolerance and ask for an error instead of a warning? → A: An optional third input to the nullspace function, a parameter structure with a tolerance field and an on-inaccurate field ('warning' default, or 'error'). Existing two-input calls behave as before apart from the storage fix and the warning.
- Q: Does the operator itself (used directly by some callers) also check the residual? → A: No. The operator gets the storage rule only; the residual check and retries live in the nullspace function, which is the entry point the callers in `src/` use. Direct operator users keep their behaviour plus the storage fix.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - An accurate nullspace on large models (Priority: P1)

A modeller asks for the nullspace of a large stoichiometric matrix, such as Harvey's, and gets a basis that the matrix annihilates to rounding accuracy in every column.

**Why this priority**: every caller (greedy extreme-ray basis, flux consistency, cycle detection, entropic FBA) builds on this basis; one wrong column corrupts all of them silently.

**Independent Test**: compute the nullspace of a matrix that reproduces the storage failure, and check each column's residual relative to the column's largest entry.

**Acceptance Scenarios**:

1. **Given** Harvey's consistent N', **When** the nullspace is computed with default settings, **Then** it has 2,218 columns and every column's relative residual is at most 1e-12.
2. **Given** a test-sized matrix that triggers the same failure with zero initial storage, **When** the nullspace is computed with default settings, **Then** every column's relative residual is at most 1e-12.
3. **Given** the existing nullspace test models, **When** the nullspace is computed, **Then** the outputs are unchanged where they were already accurate.

---

### User Story 2 - Never an inaccurate basis without notice (Priority: P1)

If, despite the storage fix, the basis is inaccurate, the function tries again with more storage and then with rank-revealing pivoting. If it is still inaccurate it tells the caller, with a warning by default or an error if the caller asks for one, and it reports the residual.

**Why this priority**: the defect was silent; the fix must make any future inaccuracy visible.

**Independent Test**: force a tolerance the factorisation cannot meet, and check that the retries run and that a warning (default) or an error (if requested) is raised, with the residual reported.

**Acceptance Scenarios**:

1. **Given** a residual tolerance smaller than the factorisation achieves, **When** the nullspace is computed, **Then** the retries are attempted in the documented order and a warning naming the residual is raised.
2. **Given** the same, with the caller asking for an error, **When** the nullspace is computed, **Then** an error naming the residual is raised.
3. **Given** any call, **When** the nullspace is returned, **Then** the caller can read the achieved maximum relative residual.

---

### User Story 3 - The greedy extreme-ray basis gets an accurate linear basis (Priority: P2)

On Harvey, the greedy extreme-ray basis no longer falls back from its sparse completion because its linear basis is inaccurate.

**Why this priority**: it is the downstream failure that exposed the defect; it is verified by a run, not a unit test.

**Independent Test**: run the greedy on Harvey's N and read its status.

**Acceptance Scenarios**:

1. **Given** Harvey's N, **When** the greedy runs with its defaults, **Then** its linear basis residual is at rounding level and its status does not report `pooledFellBack` caused by an inaccurate basis.

---

### User Story 4 - Same pattern elsewhere is found (Priority: P3)

Every other LUSOL call in `src/` that uses default initial storage is listed, and the rank function is given adequate storage in the same way.

**Why this priority**: the rank function feeds the same callers; the audit prevents a repeat.

**Independent Test**: the audit list is in the feature's research notes; the rank function's tests still pass.

**Acceptance Scenarios**:

1. **Given** the source tree, **When** the audit runs, **Then** each LUSOL call site and its storage setting is recorded.
2. **Given** the rank function, **When** it is called on the existing rank test models, **Then** the ranks are unchanged.

### User Story 5 - Defects found along the way are fixed, and the test is quick (Priority: P2)

Amendment 2026-12-17 (maintainer, after implementation of US1–US4: "Fix these defects and make the test faster before I consider commit"). Two defects in the edited functions were already recorded in `test/known-defects.md` and quarantine their tests, so those tests assert nothing: `nullSpaceOperator(S, 0)` (scaling off) always fails, and `getRankLUSOL` returns a wrong column order `q` when `A` has a zero column. The 32-bit branch of `nullSpaceOperator` never sets the rank it returns. The new test spends 17 of its 20 s in two cases that force every retry on a large matrix.

**Why this priority**: the functions are being changed and committed now; leaving known wrong results and quarantined tests in them would ship the same defects with a new header.

**Independent Test**: `testNullSpaceOperator` and `testGetRankLUSOL` assert the corrected behaviour and are no longer quarantined; `testGetNullSpace` runs in under 5 s.

**Acceptance Scenarios**:

1. **Given** `S = sparse([1 -1 0 0; 0 1 -1 0])`, **When** `nullSpaceOperator(S, 0, 0)` and `nullSpaceOperatorApply` are called, **Then** the rank is 2 and S·W = 0, as with scale 1.
2. **Given** `A = [0 1 2; 0 2 5]`, **When** `[rankA, p, q] = getRankLUSOL(A)`, **Then** rankA = 2, q is a permutation of 1:3, q(1:2) are columns 2 and 3 and q(3) = 1.
3. **Given** the new test, **When** it runs, **Then** it takes under 5 s and still covers the residual output, the warning, the error, zero nullity and the storage override.

### Edge Cases

- A matrix with zero nullity: an empty basis, residual reported as 0, no retry.
- A small or dense matrix: the storage rule must not allocate absurdly large memory; a floor and a cap apply.
- The Windows path, which does not use LUSOL: unchanged, but its residual is reported in the same way.
- The 32-bit legacy path: unchanged.
- A caller that passes a print level of 0: the warning is still raised (warnings must stay visible).
- Retry still inaccurate: the best basis found (smallest residual) is returned with the warning.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The nullspace operator MUST give LUSOL an initial storage that scales with the matrix (a multiple of its nonzeros), with a floor large enough for Harvey's N' and a cap, rather than zero.
- **FR-002**: The nullspace function MUST compute, for the returned basis, the maximum over columns of the residual relative to the column's largest entry, and return it to the caller as an additional output. Existing outputs and their order MUST NOT change.
- **FR-003**: If that residual exceeds a tolerance (default 1e-9, settable in an optional parameter structure passed as a third input), the function MUST retry: first with larger storage, then with rank-revealing (rook) pivoting. It MUST keep the basis with the smallest residual.
- **FR-004**: If the residual still exceeds the tolerance after the retries, the function MUST raise a warning by default, or an error if the parameter structure asks for one, naming the residual and the tolerance. It MUST NOT return an inaccurate basis silently.
- **FR-005**: Accurate cases MUST keep their current pivoting and scaling; only storage changes for them.
- **FR-006**: The LUSOL rank function MUST use the same storage rule.
- **FR-007**: Every LUSOL call site in `src/` MUST be listed with its storage setting in the feature's research notes.
- **FR-009**: `nullSpaceOperator` with scale 0 MUST factorise the unscaled matrix and return an operator with the identity as column scaling; results with scale 1 MUST NOT change.
- **FR-010**: `getRankLUSOL` MUST return q as a permutation of the columns of the input A when A has zero columns: the pivot order of the nonzero columns mapped back to A's indices, then the zero columns; rank and p MUST NOT change; results for A without zero columns MUST NOT change.
- **FR-011**: The 32-bit branch of `nullSpaceOperator` MUST return the rank it computes.
- **FR-012**: Code-checker findings in `nullSpaceOperator.m` and `getRankLUSOL.m` (unused variables) MUST be cleared without changing results; unused LUSOL factor extractions may be dropped.
- **FR-013**: The quarantines of `testNullSpaceOperator` and `testGetRankLUSOL` MUST be lifted with assertions of FR-009 and FR-010, and both entries removed from `test/known-defects.md`; `testGetNullSpace` MUST run the forced-retry cases on a small matrix.
- **FR-008**: The greedy extreme-ray basis MUST NOT need changing for this feature; it benefits through the nullspace function.

### Key Entities

- **Nullspace basis Z**: columns spanning the nullspace of S, S·Z = 0.
- **Relative residual**: per column, max |S·z| / max |z|; the reported figure is its maximum over columns.
- **Retry sequence**: default factorisation with the storage rule, then larger storage, then rook pivoting.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: On Harvey's consistent N', the nullspace has 2,218 columns with maximum relative residual ≤ 1e-12, with default settings.
- **SC-002**: On a test matrix that reproduces the zero-storage failure, the default call returns a basis with maximum relative residual ≤ 1e-12.
- **SC-003**: The existing nullspace, subspace and rank tests (testNullspace, testNullspaceLUSOLapply2Modes, testNullSpaceOperator, testNullSpaceOperatorApply, testGetRankLUSOL, testCheckNullspaceBasis, testNullspaceAccuracyTarget, testGreedyExtremeRayBasis) pass unchanged.
- **SC-004**: When the tolerance cannot be met, 100% of calls raise a warning (default) or an error (if requested) naming the residual.
- **SC-005**: On Harvey, the greedy extreme-ray basis reports a linear basis residual at rounding level and does not fall back to `pooledFellBack` because of it (verified by a documented run, not CI).
- **SC-007**: The two `known-defects.md` entries for these functions are removed and their tests assert the expected results of US5 scenarios 1 and 2.
- **SC-008**: `testGetNullSpace` runs in under 5 s (was 20 s).
- **SC-009**: The code checker reports no issue in the four touched source and test files of US1–US5, other than ones on lines outside the functions' executable code.
- **SC-006**: The default call on the existing test models takes no more than 1.5 times its current time.

## Assumptions

- The defect is in LUSOL's storage handling when started from zero storage, as the experiments indicate; the fix supplies storage rather than changing LUSOL itself (external code, read-only).
- The tolerance default of 1e-9 relative is loose enough not to trigger retries on any accurate case seen (all ≤ 1e-13) and tight enough to catch the defect (0.1).
- A warning by default keeps backward compatibility for callers that tolerated the old behaviour; callers wanting a hard stop opt in.
- Harvey's data lives outside the repository, so SC-001 and SC-005 are documented reproducibility checks (Principle III); SC-002 uses a matrix that can live in the test suite. If no small matrix reproduces the failure, SC-002 is met by forcing the retry path with a tight tolerance and the storage rule is checked directly.

## Out of Scope

- The sparsity of the basis (feature 20261217-001148).
- Changing the default pivoting for accurate cases.
- Changes to LUSOL itself or its MATLAB interface (external).
- The greedy extreme-ray basis's own logic.

## Dependencies

- LUSOL 64-bit interface (`lusol_obj`) on the path.
- Feature 20261217-001148 findings for the evidence; feature 20261216-143300 shares the branch.

## Traceability

| Acceptance criterion | Discharging test | src/<domain>/ function under test |
|----------------------|------------------|-----------------------------------|
| US1-1 / SC-001 | documented reproducibility check (Harvey, data outside repo) | src/analysis/subspaces/nullspace/getNullSpace |
| US1-2 / SC-002 / FR-001 | testGetNullSpace (new) under test/verifiedTests/analysis/testNullspace/ | src/analysis/subspaces/nullspace/nullSpaceOperator |
| US1-3 / SC-003 / FR-005 | existing nullspace, subspace and rank tests | src/analysis/subspaces/nullspace/getNullSpace |
| US2-1, US2-2 / SC-004 / FR-003, FR-004 | testGetNullSpace (new) | src/analysis/subspaces/nullspace/getNullSpace |
| US2-3 / FR-002 | testGetNullSpace (new) | src/analysis/subspaces/nullspace/getNullSpace |
| US3-1 / SC-005 / FR-008 | documented reproducibility check (Harvey greedy run) | src/analysis/topology/extremeRays/optimalRays/greedyExtremeRayBasis |
| US4-1 / FR-007 | research.md audit table — (no source function) | — |
| US4-2 / FR-006 | testGetRankLUSOL (existing) | src/analysis/subspaces/rank/getRankLUSOL |
| SC-006 | timing recorded in the reproducibility check | src/analysis/subspaces/nullspace/getNullSpace |
