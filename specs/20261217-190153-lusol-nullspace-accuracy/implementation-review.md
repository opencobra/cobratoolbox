# Implementation Review

## Summary

Fix the silent corruption of the LUSOL nullspace basis on large models (zero initial LUSOL storage), add a residual check with retries and a warning/error to getNullSpace, and give getRankLUSOL the same storage rule. Root cause confirmed without touching src/: with a scratch shadow of nullSpaceOperator (nzinit 1e7), getNullSpace(N') on Harvey is exact (4.05e-14) and greedyExtremeRayBasis completes (`remainingDirections = pooled`, 2,218 of 2,218, 154 s; before: `pooledFellBack`, incomplete after 7,310 s).

## Embedded Core Commands Completed
- constitution: checked / specify / clarify (auto, 2 answers) / checklist (numerics.md) / plan / tasks / analyze: done 2026-12-17

## Cross-Artifact Analysis Summary
0 blocking, 0 should-fix, 4 acceptable (C1, C2, I1, U1), 1 deferred (D1: direct test of nullSpaceOperator's new options input). Coverage 100%.

## Proposed Implementation Scope
- Tasks proposed: T001–T018 (all)
- First independently testable slice: Phases 1–3, T001–T010 (storage rule, residual check, testGetNullSpace, Harvey nullspace check)
- Files likely to change: src/analysis/subspaces/nullspace/getNullSpace.m, src/analysis/subspaces/nullspace/nullSpaceOperator.m, src/analysis/subspaces/rank/getRankLUSOL.m (storage only); new test/verifiedTests/analysis/testNullspace/testGetNullSpace.m; test/known-defects.md only if T001 finds a pre-existing failure
- Files that should NOT change: greedyExtremeRayBasis.m and every other caller, nullSpaceOperatorApply.m, LUSOL interface (external), existing tests

## Tests and Validation Expected
1. testGetNullSpace (new, red then green)
2. testNullspace, testNullspaceLUSOLapply2Modes, testNullSpaceOperator, testNullSpaceOperatorApply, testGetRankLUSOL, testCheckNullspaceBasis, testNullspaceAccuracyTarget, testGreedyExtremeRayBasis (unchanged, pass)
3. reproduceHarveyNullspace.m, reproduceHarveyGreedy.m (documented checks, data outside the repo)

## Blocking Issues
None.

## Acceptable Risks
- A small reproducer of the storage defect may not exist (C1); covered by the forced-retry test and the Harvey check.
- Storage floor 1e7 entries (~120 MB) on every LUSOL nullspace call.

## Human Approval
- Approved: yes (intent); implementation invocation pending
- Approved option: Approve all (Recommended)
- Approved tasks/scope: T001–T018
- Required implementation invocation per constitution: /speckit-implement, or the agent-assign pipeline (assign -> validate -> execute)
- Date (UTC): 2026-12-17
