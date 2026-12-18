# Baseline (T001, before any source change)

Run 2026-12-17, `matlab -batch` (R2026a, initCobraToolbox agent mode), one test after another.

| Test | Result | Wall time |
|---|---|---|
| testNullspace | PASS | 1.1 s |
| testNullspaceLUSOLapply2Modes | PASS | 0.1 s |
| testNullSpaceOperator | PASS (quarantined: asserts nothing) | 0.1 s |
| testNullSpaceOperatorApply | PASS | 0.1 s |
| testGetRankLUSOL | PASS (quarantined: asserts nothing) | 0.1 s |
| testCheckNullspaceBasis | PASS | 1.6 s |
| testNullspaceAccuracyTarget | PASS | 0.2 s |
| testGreedyExtremeRayBasis | PASS | 138.5 s |

No pre-existing failure.

## New test before the fix (T005)

`testGetNullSpace` on unchanged source: **FAIL** (red), 0.9 s, `Error using getNullSpace: Too many output arguments.` at case (a), line 39 (`[Z, rankS, residual] = getNullSpace(A, 0)`).

## After the fix (T008, T014), final source

Run 2026-12-17, `matlab -batch`, same order, final source (storage rule `min(5e8, max(1e5, 5·nnz))`, research R7).

| Test | Result | Wall time (before) |
|---|---|---|
| testGetNullSpace (new) | PASS, cases (a)–(e) | 20.0 s (red before) |
| testNullspace | PASS | 0.6 s (1.1 s) |
| testNullspaceLUSOLapply2Modes | PASS | 0.0 s (0.1 s) |
| testNullSpaceOperator | PASS (quarantined: asserts nothing) | 0.1 s (0.1 s) |
| testNullSpaceOperatorApply | PASS | 0.1 s (0.1 s) |
| testGetRankLUSOL | PASS (quarantined: asserts nothing; correction 2026-12-18, T019: this row first said "ranks asserted unchanged") | 0.1 s (0.1 s) |
| testCheckNullspaceBasis | PASS | 1.5 s (1.6 s) |
| testNullspaceAccuracyTarget | PASS | 0.2 s (0.2 s) |
| testGreedyExtremeRayBasis | PASS | 135.4 s (138.5 s) |

Warnings: the same set as the baseline, plus the one `getNullSpace:inaccurate` that case (b) raises on purpose. testGetNullSpace's 20 s is mostly cases (b) and (c), which run all three attempts, including rook pivoting, on modelLargeA.

testGetNullSpace (a): 4,117 columns, rank 20,377, residual 5.0e-12; (b): warning raised, returned residual 3.8e-12; (e): `nzinit` 1 gives residual 5.0e-12.

## Default-call time (SC-006)

`getNullSpace(M, 0)`, mean per call. "Before" is HEAD, run as a scratch shadow copy:

| Matrix | Before | After | Ratio |
|---|---|---|---|
| magic(4) | 0.0185 s | 0.0096 s | 0.5 |
| E. coli core S | 0.0116 s | 0.0084 s | 0.7 |
| E. coli core S' | 0.0100 s | 0.0085 s | 0.9 |
| modelLargeA | 0.3950 s | 0.4576 s | 1.16 |
| modelLargeA' | 0.1898 s | 0.2146 s | 1.13 |

With the plan's first rule (floor 1e7, 20·nnz), small matrices took about 0.44 s per call (about 50× slower) and modelLargeA' 2.1×. That is why the rule was revised (research R7).

## T022: red run of the rewritten quarantined tests (current source, 2026-12-18)

| Test | Result | Failure |
|---|---|---|
| testNullSpaceOperator | FAIL | scale 1 passed; scale 0: "Unrecognized function or variable 'A'." at nullSpaceOperator line 164 |
| testGetRankLUSOL | FAIL | "LUSOL, matrix 1: q is not a permutation of 1:3" ([0 1 2; 0 2 5]) |

## T027: after the US5 fixes (2026-12-18, `matlab -batch`, R2026a, one session)

| Test | Result | Time |
|---|---|---|
| testGetNullSpace | PASS | 1.8 s (was 20.0 s; SC-008 < 5 s) |
| testNullSpaceOperator | PASS (now asserts: scale 1 and 0 rank 2, max\|S·W\| 0; lusolOptions; dense S) | 0.1 s |
| testGetRankLUSOL | PASS (now asserts: rank, p and q permutations, independence, zero columns last; LUSOL and MATLAB LU fallback; 4 matrices) | 0.5 s |
| testNullspace | PASS | 0.6 s |
| testNullspaceLUSOLapply2Modes | PASS | 0.1 s |
| testNullSpaceOperatorApply | PASS | 0.1 s |
| testCheckNullspaceBasis | PASS | 1.6 s |
| testNullspaceAccuracyTarget | PASS | 0.2 s |
| testRank (added: also calls getRankLUSOL) | PASS | 2.3 s |
| testGreedyExtremeRayBasis | PASS | 134.7 s |

Warnings: as in T008, plus the fallback warning raised on purpose by testGetRankLUSOL's stub and the two raised by testRank's own stubs (testRank was not in the T008 set).

## T028

- Code checker: no findings in nullSpaceOperator.m, getRankLUSOL.m, getNullSpace.m, testNullSpaceOperator.m, testGetRankLUSOL.m, testGetNullSpace.m (SC-009).
- reproduceHarveyNullspace.m: `RESULT columns 2218, rank 55765, relative residual 1.4e-14, max|N'Z| 4.05e-14, warning '', 0.7 s`, identical to reproduceHarveyNullspace-expected.md (SC-001 unchanged).
