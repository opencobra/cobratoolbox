# Numerics and Backward-Compatibility Checklist: Accurate LUSOL nullspace

**Purpose**: Requirements-quality checks (not implementation tests) for residual definition, tolerance, retries, warning visibility, unchanged outputs and test placement
**Created**: 2026-12-17
**Feature**: [spec.md](../spec.md)
**Depth / audience**: standard, PR reviewer. Auto mode: defaults taken, no questions asked.

## Requirement Clarity

- [x] CHK001 - Is the residual measure defined precisely (per column, max |S·z| over max |z|, then the maximum over columns)? [Clarity, Spec §Key Entities, §FR-002]
- [x] CHK002 - Is the default tolerance quantified and is how to change it specified? [Clarity, Spec §FR-003, §Clarifications]
- [x] CHK003 - Is the retry order stated unambiguously (larger storage, then rook pivoting) and is which basis is returned after retries defined? [Clarity, Spec §FR-003]
- [x] CHK004 - Are the storage rule's multiple, floor and cap given as numbers, or explicitly deferred to the plan? [Clarity, Gap, Spec §FR-001]

## Requirement Completeness

- [x] CHK005 - Is the behaviour when the tolerance still cannot be met specified for both the default and the opt-in error mode? [Completeness, Spec §FR-004]
- [x] CHK006 - Is the residual made available to callers in a way that leaves existing outputs and their order unchanged? [Completeness, Spec §FR-002]
- [x] CHK007 - Is the scope of the residual check placed (nullspace function only) and the operator's change limited to storage? [Completeness, Spec §Clarifications]
- [x] CHK008 - Are other LUSOL call sites covered (audit plus the rank function)? [Completeness, Spec §FR-006, §FR-007]

## Requirement Consistency

- [x] CHK009 - Is the 1e-9 retry tolerance consistent with the 1e-12 success criterion (success measured on the result, the tolerance only triggers retries)? [Consistency, Spec §FR-003, §SC-001]
- [x] CHK010 - Is "accurate cases keep their pivoting and scaling" consistent with the storage change applying to every call? [Consistency, Spec §FR-005, §FR-001]

## Acceptance Criteria Quality

- [x] CHK011 - Are the success criteria numeric and checkable (column count, residual bound, warning rate, time ratio)? [Measurability, Spec §SC-001..SC-006]
- [x] CHK012 - Are the criteria that depend on data outside the repository marked as documented reproducibility checks? [Measurability, Spec §Assumptions, §Traceability]

## Scenario and Edge Case Coverage

- [x] CHK013 - Are zero nullity, small/dense matrices, the Windows path, the legacy 32-bit path and printLevel 0 addressed? [Coverage, Spec §Edge Cases]
- [x] CHK014 - Is the behaviour specified when the storage floor would exceed available memory? [Edge Case, Gap]

## Backward Compatibility and Placement

- [x] CHK015 - Are the existing tests that must pass unchanged listed by name? [Completeness, Spec §SC-003]
- [x] CHK016 - Is the new test's location and one-test-file-per-function naming given? [Traceability, Spec §Traceability]
- [x] CHK017 - Is it stated that warnings stay visible even at printLevel 0 (constitution VII-B)? [Consistency, Spec §Edge Cases]

## Notes

- CHK004: numbers deliberately left to the plan (a technical choice); resolved in plan.md Constraints: nzinit = min(5e8, max(1e7, 20·nnz(A))), retry ×10 under the same cap.
- CHK014: resolved in plan.md: cap 5e8 nonzeros (about 6 GB); a LUSOL allocation failure below that propagates as an error (no silent fallback).
