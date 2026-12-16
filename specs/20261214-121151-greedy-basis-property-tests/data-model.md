# Data model

No persistent data is created. The entities the tests reason about:

| Entity | Fields | Rules |
|---|---|---|
| Operative matrix `Sop` | `m x n`; `model.S`, restricted to `SConsistentRxnBool` when `internalStoichiometriMatrixLeftNullspace` is true; transposed for `'right'` | built exactly as `greedyExtremeRayBasis` and `checkNullspaceBasis` build it |
| Nullity `k` | `size(Sop, 1) - rank(Sop)` from `getNullSpace` | taken from `checkNullspaceBasis`'s `report.nullity` |
| Returned basis `Zpos` | `k x m` (left), `n x k` (right); sparse, non-negative | judged only by properties (verdict below), never against a stored basis |
| Ray | one row (left) / column (right) of `Zpos`; support `s = ray > 0` | extreme iff `nnz(s) - rank(full(Sop(s,:))) == 1` (left orientation) |
| Status | `outcome`, `raysFound`, `nLPSolves`, `lusolSeed`, `remainingDirections`, `nRestarts` | `outcome` and `raysFound` are judged; `nLPSolves` only against a same-session rerun |
| Verdict | see [contracts/assertValidBasis.md](contracts/assertValidBasis.md) | `failed` names the first property that failed |

Removed fixtures: `greedyBiasOffBaseline.mat`, `greedyReproductionReference.mat`,
`greedyIDopaNeuroCLeftBaseline.mat`.
