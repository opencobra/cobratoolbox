# Expected output: reproduceHarveyNullspace.m (SC-001)

This is a documented script rather than an automated test, because the data (`harveyNL.mat`) is not in the repository.

Recorded 2026-12-17 on the final source (T010):

```
N' is 78381 x 57983 with 280927 nonzeros
RESULT columns 2218, rank 55765, relative residual 1.4e-14, max|N'Z| 4.05e-14, warning '', 0.7 s
```

Expected: 2,218 columns, relative residual ≤ 1e-12, and no `getNullSpace:inaccurate` warning. Before the fix, the same call returned one column with relative residual 0.1 (29,548 nonzeros, 43 violated rows) and no warning.
