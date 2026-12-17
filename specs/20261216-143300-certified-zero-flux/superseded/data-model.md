# Data model: Certified zero flux entries

Dimensions: m metabolites (rows of S kept by `cycleFreeFlux`), n reactions, p internal (`SConsistentRxnBool`) reactions, clt enforced coupling rows, k flux vectors.

| Entity | Shape | Meaning | Rules |
|---|---|---|---|
| A | (m + clt) × n | constraint rows used for tolerances: [S; C_enforced] | C included only when coupling is enforced |
| τ | scalar | zero tolerance, margin · feasTol | margin default 10 |
| eps | n × 1 | per-reaction tolerance, τ / max_i \|A_ij\| | τ where column j is all zero |
| Z | logical n × 1 | declared zero set | \|v_j\| ≤ eps_j, bounds admit 0 within τ, joint check ‖A(:,Z)v_Z‖∞ ≤ τ |
| fluxSign | n × 1 in {−1, 0, 1} | classification | 0 on Z, sign(v_j) elsewhere |
| support | logical n × 1 | entries free in the polishing LP | ~Z_int, all exchanges, all bounds-excluding-zero |
| polishInfo(i) | struct | per-vector diagnostic | fields below |

`polishInfo(i)` fields:

- `polished` (logical): true if the exact-zero LP was solved and its result returned.
- `stat`, `origStat`: status of the polishing LP (canonical and solver-native), or NaN / '' if not attempted.
- `nZeroed` (integer): number of internal entries fixed to zero.
- `residualSteadyState` (scalar): ‖S v − b‖∞ of the returned vector (absolute).
- `residualCoupling` (scalar): max(0, max(C v − d)) for enforced coupling, else 0.
- `maxBoundViolation` (scalar): max over j of max(lb_j − v_j, v_j − ub_j, 0).

State per flux vector: QP solved → classify (Z) → polishing LP → {polished | fallback (QP result, polished = false)}. With `exactZero = false`: QP result, `polished = false`, `stat = NaN`.
