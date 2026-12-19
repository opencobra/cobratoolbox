# Expected output: reproduceHarveyGreedy.m (SC-005)

This is a documented script rather than an automated test, because the data (`harveyNL.mat`) is not in the repository. It needs gurobi.

Recorded 2026-12-17 on the final source (T012), using the repository's getNullSpace with no shadow copy on the path:

```
RESULT rows 2218 of 2218, nnz 541950, densest [47894 47853 47833 47833 47830 47711 47711 47604 47276 47276 47274 2180], max |B*N| 6.34e-15, 137 s
STATUS outcome = complete
STATUS terminationReason = basisComplete
STATUS raysFound = 2218
STATUS raysExpected = 2218
STATUS residualAbsolute = 6.3409e-15
STATUS remainingDirections = pooled
STATUS raysPooled = 11
STATUS nPooledLPs = 14
STATUS message = Complete basis: 2218 of 2218 rays, scaled residual 3.8052e-19.
```

Expected: `remainingDirections = pooled`, outcome `complete`, 2,218 rows. This matches the exploration run with the shadow copy of nullSpaceOperator (154 s, 541,950 nonzeros). Before the fix, the pooled completion fell back (`pooledFellBack`) and the run was still incomplete after 7,310 s.
