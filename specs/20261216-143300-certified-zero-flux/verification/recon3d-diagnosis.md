# T033 Recon3D after: failure and diagnosis (2026-12-16)

`recon3d-after.txt` (the code as applied): `checkModelProperties` on Recon3DModel_301, rng(0), gurobi.

| | thermo consistent | fwd | rev | findThermoConsistentFluxSubset |
|---|---|---|---|---|
| develop (recon3d-before.txt) | 10600 | 8421 | 7475 | 13.3 s, 7 iterations |
| as applied (recon3d-after.txt) | **0** | 0 | 0 | 54.6 s; 8706 undecided |
| A: certificate fix (scratchpad) | 10558 (42 lost, 0 gained) | 7690 | 2075 | 964.8 s, 35 iterations |
| B: certificate fix + exact-zero LP retry (scratchpad) | 10539 (61 lost, 0 gained) | 7416 | 1807 | 739.7 s |

FBA overhead is within the limit: median solve 0.1290 s after, 0.1262 s before (`solver-overhead-after.txt`).

## Causes

1. **Regularised QP trades steady state for sparsity.** On Recon3D, the regularised QP returns
   |S vQP − b|∞ = 4.6e-4 and 7.2e-4 for an input balanced to 1.7e-12: the balance slack is penalised
   by 100·r², which is cheap at 1e-4. This is develop's QP, unchanged. Fixing to zero the 3788 entries
   with |vQP| ≤ feasTol then makes the exact-zero LP infeasible. The same LP without the fixed zeros is
   OPTIMAL; without the objective row it stays infeasible.
2. **certifyFluxSigns is all-or-nothing.** A witness that misses certTol (1e-9) on any row certifies
   nothing. On the cycle-free vertices, 2 rows of 5835 are missed by 3.5e-8. Their only nonzero entries
   are three biomass-like reactions at exactly 1e-6. They are non-internal, held to v0 ± feasTol with
   v0 = 0, and the LP parks them at the edge of that window. Their only producers are zero. As a result,
   all 6173 signs are undecided.
3. **Sparser vectors make the randomised search longer.** With noise zeroed, optCardThermo's first
   vector has 6171 nonzeros against develop's 10078, and its first iteration covers 58% of internal
   reactions against 95%. Iterations: 35 against 7. Time per iteration also rises, about 27 s against
   2 s; this has not been profiled.

## Fixes tried (scratchpad only, not in the repository)

- certifyFluxSigns: when the correction cannot satisfy some rows, set the entries of those rows that may be
  zero to zero in the witness (they become undecided) and correct again. On the captured vectors: 5–7
  undecided of about 6000, witness residual 1e-14; on optCardThermo's LP vectors 474–618 undecided of
  about 9000.
- cycleFreeFlux: if the exact-zero LP is infeasible, solve it again without the fixed zeros (still exact
  steady state, the input's signs, basic solution); fall back to the QP only if that also fails.

## Open questions

- Develop's reverse count (7475) appears to rest largely on noise-level entries: about 3900 of its
  10078 nonzeros are within feasTol scale. This has not been confirmed per reaction. A loopless-FBA
  arbiter on a sample is needed: the 42–61 reactions lost, and a sample of the reverse directions lost.
- The time per iteration has not been attributed (certification, exact-zero LP, or both).

## After both fixes, plus the certTol witness rule and reduced-model field mapping (repository code, 2026-12-17)

`recon3d-after.txt`: thermo consistent 10569 (fwd 7708, rev 2063), 0 undecided, no exact-zero fallback. Against
develop, 31 reactions are lost and none gained. FBA median solve 0.1294 s. `findThermoConsistentFluxSubset` took
1675 s, but the timing is not clean: the load average rose from 19 to 58 during the run, when the closed-network
runs started beside it. The as-applied result is kept in `recon3d-after-asapplied.txt`.

## Closed-network check, fresh run (2026-12-17)

Part 1 (closed-check-develop.txt, closed-check-feature.txt, identical for both codes): the LUSOL nullspace
basis of S(:, internal) has rank 5597, dimension 3194; row maxima of the column-scaled basis have a clean
gap (2204 below 1e-15, none in [1e-15, 1e-4), 6587 above). Closed reversible flux consistency gives
6587 internal reactions, equal to the support at every tolerance from 1e-12 to 1e-4.

Part 2 never finished: both codes stalled 13.5 h after "0 forced internal reactions" and were stopped.
Cause, pre-existing in develop (lines unchanged by this feature): in findThermoConsistentFluxSubset the
`while setIncentives` loop repeats until `any(model.g0(~model.SConsistentRxnBool))`. On a closed network
every exchange is flux inconsistent and removed, so `~model.SConsistentRxnBool` is empty, `any([])` is
false and the loop never ends. Reproduced on closed e_coli_core (forced bounds relaxed to allow 0): the
"No exchange reaction is being optimised" message printed 17.4 million times in 5 min.

Fixed in this feature (approved by the user 2026-12-17, a deviation outside tasks.md): the condition is
now `nExRxn == 0 || any(...)`. New section "a closed network" in testCheckModelProperties (the loop model
with both exchanges fixed to 0: only the loop is flux consistent, nothing is thermodynamically
consistent); testCheckModelProperties PASSED 86.2 s. The closed Recon3D check was not rerun, at the
user's request.
