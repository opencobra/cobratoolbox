# Research: Accurate LUSOL nullspace

## R1. Cause of the corrupt column

- Decision: treat zero initial storage (`nzinit = 0`) as the cause and fix it by supplying storage.
- Rationale: on Harvey's N' the same factorisation with only `nzinit` changed (0 → 1e7 or 1e8) turns one corrupt column (relative residual 0.1, 43 violated rows) into an exact basis (1.4e-14), with the same rank 55,765 and inform 1 in both cases (feature 20261217-001148 findings, `lusolBasisAccuracy.m`). `luset()` defaults and no options behave identically, so the storage is the only difference.
- Alternatives considered: switching pivoting to TRP by default (exact on Harvey but 5x slower and denser: 224,596 vs 176,042 nonzeros); rejected for accurate cases by FR-005, kept as the second retry.

## R2. Storage rule

- Decision: `nzinit = min(5e8, max(1e7, 20·nnz(A)))`; retry with 10× that, same cap.
- Rationale: 1e7 suffices on Harvey (nnz(N) ≈ 2e5, so 20·nnz ≈ 4e6 and the floor applies). The floor costs about 120 MB of LUSOL arrays (12 bytes per entry), negligible. The cap, 5e8 entries ≈ 6 GB, bounds memory (checklist CHK014). 20·nnz follows LUSOL's guidance that storage several times nnz(A) avoids repeated compressions; larger models scale with it.
- Alternatives considered: a fixed 1e8 (≈1.2 GB on every call, wasteful for small models); a pure multiple of nnz (too small for small models with heavy fill).

## R3. Residual measure and tolerance

- Decision: per column, max|S·z| / max|z|; report the maximum over columns. Retry when it exceeds `param.tol`, default 1e-9.
- Rationale: scale-free per column, so one large column cannot hide a bad small one; it is the measure that exposed the defect. Accurate cases measured at ≤ 1e-13 (Harvey 1.4e-14, Recon3T 1.8e-14 absolute, iDopaNeuroC 2.6e-15), the defect at 0.1: 1e-9 separates them with margin.
- Alternatives considered: `norm(S*Z, inf)` as printed now (absolute, depends on scaling of Z; Harvey's corrupt Z gave 2, while a correct but large-entry Z could exceed a fixed bound).

## R4. Failure behaviour

- Decision: warning by default (`getNullSpace:inaccurate`), error on request (`param.onInaccurate = 'error'`), best basis returned with the warning.
- Rationale: backward compatible (no caller starts erroring), and never silent. Warnings stay visible at every printLevel (constitution VII-B).

## R5. LUSOL call-site audit (FR-007)

| File | Line | Call | Storage | Action |
|---|---|---|---|---|
| `src/analysis/subspaces/nullspace/nullSpaceOperator.m` | 151 | `lusol_obj(A')` | default (0) | storage rule (this feature) |
| `src/analysis/subspaces/rank/getRankLUSOL.m` | 112 | `lusol_obj(A)` | default (0) | storage rule (this feature) |
| `nullSpaceOperator.m` 32-bit branch | ~95 | `lusolFactor(A', options)` | `nzinit = 1e7` | unchanged (legacy) |

Search: `grep -rn "lusol_obj(\|lusolFactor(" src --include=*.m`, comments excluded.

Final state (T015, after implementation): three calls remain, all with explicit storage:
`nullSpaceOperator.m:172` `lusol_obj(A', options)` (storage rule, overridable by `lusolOptions`);
`getRankLUSOL.m:121` `lusol_obj(A, options)` (storage rule); `nullSpaceOperator.m:125`
`lusolFactor(A', options)` (32-bit branch, `nzinit = 1e7`, unchanged). No call with default storage remains in `src/`.

## R7. Storage rule revised during implementation (deviation from plan)

- Decision: `nzinit = min(5e8, max(1e5, 5·nnz(A)))` instead of the plan's `min(5e8, max(1e7, 20·nnz(A)))`; retry ×10 (50·nnz) unchanged.
- Rationale (measured 2026-12-17): the 1e7 floor made every call on a small matrix about 0.44 s instead of about 0.009 s (magic(4), E. coli core S and S'), about 50× and against SC-006; on modelLargeA the 20× multiple made the default call 1.53× (A) and 2.1× (A') slower. On Harvey's N' (280,927 nonzeros) the basis is exact (max relative residual 1.4e-14) at 5×, 10×, 20× and 50× nnz and at 1e7, and wrong only at 0. With 5×nnz: small matrices 0.008–0.010 s per call (before 0.010–0.019 s), modelLargeA 0.46 s (before 0.40 s, 1.16×), modelLargeA' 0.21 s (before 0.19 s, 1.13×). If 5× were too little on another matrix, the residual check starts the ×10 retry.
- Alternatives: keep the 1e7 floor (rejected, SC-006); no floor (1e5 costs the same as 0 on small matrices and avoids nzinit 0 for very sparse input).

## R6. Test feasibility for the storage defect

- Decision: the new test forces the retry path with an unreachable tolerance (`param.tol = 0`) and checks the warning, the error mode and the residual output; it also checks that an explicit tiny storage (`param.nzinit`, a testing override passed through to LUSOL) is repaired by the retries if it reproduces the defect on `modelLargeA`, and otherwise records that it does not.
- Rationale: the Harvey matrix is not in the repository; a small reproducer may not exist (spec Assumptions).
- Result (T002, 2026-12-17, probe `probeTinyNzinit.m` in session scratch): on `modelLargeA.mat` (variable `A`, 20,877 × 24,494, 301,142 nonzeros), the scaled factorisation used by nullSpaceOperator gives the same exact basis for `nzinit` = 0, 1, 10, 100, 1e3, 1e4 and 1e7: for A, rank 20,377, nullity 4,117, max relative residual 5.0e-12; for A', nullity 500, max relative residual 2.1e-13; no column above 1e-9. LUSOL grows its arrays as needed here, so the storage defect is **not reproducible** on this matrix. Test case (e) is therefore skipped with the reason printed, and the retry path is covered by `param.tol = 0`. Note: the accurate basis of A has relative residual 5e-12, above SC-001's 1e-12 (which applies to Harvey); test case (a) asserts ≤ 1e-10 on modelLargeA.
