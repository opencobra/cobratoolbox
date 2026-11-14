# Data Model: orthogonal bias state inside greedyExtremeRayBasis

All state is local to one call; nothing persists between calls, and nothing is added to the checkpoint file.
In left mode, `nVar` is the number of metabolites of the operative matrix; in right mode it is the number of
reactions. `d` is the nullity (`nVar - rankS`).

| Entity | Shape | Built | Updated | Invariant |
|---|---|---|---|---|
| `Q`: orthonormal nullspace basis | `nVar x d` | once, after `getNullSpace`, if `param.orthogonalBias` and `nVar*d <= maxElementsForSpectrum` | never | `Q'*Q = I` to rounding; `range(Q) = range(Z')` |
| `C`: held-ray coordinates | `nBases x d` | from the kept supplied vectors (`keptBasis*Q`), or empty | one row appended per accepted ray; rebuilt from the kept vectors on restart | `C = Zpos(1:nBases,:)*Q` to rounding |
| `g`: unspanned random direction | `nVar x 1` | per biased draw: `Q*(r - Qc*(Qc'*r))`, where `r = randn(d,1)` and `Qc` is the thin-QR basis of `C'` | not reused | `C*(Q'*g) = 0` to rounding; random |
| `beta`: bias weight | scalar in [0,1] | per draw, from `f = nBases/raysExpected` by the schedule chosen in research R3 | — | `beta = 0` when `nBases = 0`; non-decreasing in `f` |
| `obj`: biased objective | `nVar x 1`, at least 0 | `(1-beta)*u/norm(u) + beta*objectiveFromDirection(g)` | — | non-negative; equals today's draw when `beta = 0` or the bias is off |
| `nBiasedObjectives` | integer | 0 | incremented when an objective with `beta > 0` is passed to the LP | equals the count of such LPs, excluding targeted objectives and sign retries |

## State transitions

- **Bias off** (`param.orthogonalBias = false`): `Q` is never built, `obj` is today's draw, and the random
  stream is untouched.
- **Not initialised** (above the size gate): the same as off, but `status.orthogonalBias = 'notInitialised'`.
- **On**:
  - `beta` follows the fraction found;
  - a stall (`nfail >= nfailMax`) hands over to the targeted objective unchanged;
  - after the targeted attempt, the next non-targeted draw is biased again.
