# Data model: sparsest non-negative left nullspace basis

All state is local to one call of `greedyExtremeRayBasis`. Nothing persists between calls except the existing
checkpoint file.

| Entity | Shape / type | Lifetime | Notes |
|---|---|---|---|
| `sparseOn` | logical | call | `param.sparseBasis`, default `true`; validated like `orthogonalBias` (`greedyExtremeRayBasis:invalidParam`) |
| `covered` | `1 x nVar` logical | rebuilt on restart | metabolites in the support of any held ray, including kept supplied vectors. It is the existing `nonZeroColumnsBool`, kept current on every acceptance and exchange |
| `unreachable` | `1 x nVar` logical | call (survives restarts) | phase-A anchors whose LP was infeasible: no non-negative vector contains them |
| `anchorOrder` | `nVar x 1` index | call | a random permutation drawn once when the aim is on. It is the only extra random draw in phase A |
| `pool` | struct array: `w` (sparse ray), `anchor` (index, 0 for phase B), `support` (count) | rebuilt on restart | candidates not yet accepted, sorted by `support` at selection |
| `poolSize` | scalar | call | from R2/T-research; default fixed in code, not a param |
| Exchange state | `nExchanges`, `exchangeTime` | call | the pass runs once after the search loop; `cutShort` is set if `maxTime` stops it |
| Status additions | see the contract | every return path | `.sparseBasis` (`'on'`, `'off'`, `'cutShort'`), `.basisNonzeros`, `.maxRowSupport`, `.nAnchoredObjectives`, `.nExchanges` |

## State transitions (per attempt, aim on)

1. **Pool empty and uncovered reachable anchors left**: solve up to `poolSize` phase-A LPs. Infeasible anchors
   become `unreachable`.
2. **Pool empty, every reachable metabolite covered, rays missing**: phase B, `+g` then `-g`. If both are
   infeasible, fall back to the existing random or targeted attempt (counts toward `nfail`).
3. **Selection**: take the sparsest pool candidate.
   - If its anchor is covered meanwhile, do a rank test (as acceptance does) and drop it if it is dependent.
   - Then the unchanged accuracy test; on rejection, `nRejectedForAccuracy` and `nfail` as now.
4. **Accept**: append to `Zpos`, update `covered`, the checkpoint, and the orthogonal-bias coordinates if the bias
   is initialised.
5. **After the loop**: if the outcome is complete or incomplete and time remains, run the exchange pass. Then
   recompute every status field on the returned basis.
