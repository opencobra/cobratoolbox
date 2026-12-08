# Contract: greedyExtremeRayBasis additions (feature 20261115-192306)

The signature is unchanged: `[Zpos, Z, status] = greedyExtremeRayBasis(model, param)`. Everything below is
additive, except the documented change of default of `param.sparseBasis`.

## Optional inputs

| Field | Type | Default | Meaning |
|---|---|---|---|
| `param.lusolSeed` | logical scalar | `true` | Hold the sign-definite columns of the LUSOL nullspace basis as the first rays, after any kept `initialBasis` vectors. `false` is for reproducing earlier releases only |
| `param.remainingDirections` | char | `'pooled'` | How the directions the seed does not cover are filled. `'pooled'`: pooled anchored λ-space LPs with the matroid greedy rule over the pool. `'search'`: the existing randomised search. `'milp'`: `'pooled'`, then MILP exchanges until no ray can be replaced by a strictly sparser one; slower, and never the default |
| `param.remainingPoolSize` | positive integer | `20` | Anchors per round in `'pooled'` and `'milp'` (20 is exact on ecoli_core for 10 of 10 seeds, 10 for 9 of 10) |
| `param.milpTimeLimit` | positive scalar, seconds | `300` | Time limit of each MILP in `'milp'` |
| `param.sparseBasis` | logical scalar | **`false`** (was `true`) | The anchored construction of feature 20261114-235801; opt-in, applied by the existing search to directions still missing |
| `param.testHook.lusolUnavailable` | logical | absent | TEST ONLY: behave as if LUSOL were unavailable |
| `param.testHook.noPoolGreedy` | logical | absent | TEST ONLY: skip the final pool greedy of `'pooled'`, to give the MILP exchange something to improve |

Invalid values raise `greedyExtremeRayBasis:invalidParam`.

Every strategy starts from the LUSOL seed. Only `lusolSeed = false` or LUSOL being unavailable starts without it.
When LUSOL is unavailable:
- one `greedyExtremeRayBasis:noLUSOL` warning is issued, naming `computer('arch')`;
- `'pooled'` falls back to `'search'`;
- `'milp'` runs its exchange on the basis the search returns.

## New status fields (present on EVERY return path)

| Field | Values | Meaning |
|---|---|---|
| `status.lusolAvailable` | logical | LUSOL was found for `computer('arch')` |
| `status.lusolSeed` | `'on'`, `'off'`, `'unavailable'`, `'notAttempted'` | Whether the seed was used |
| `status.lusolSeedCandidates` | integer | sign-definite LUSOL columns |
| `status.lusolSeedKept`, `.lusolSeedDependent`, `.lusolSeedRejected` | integers | partition of the candidates |
| `status.remainingDirections` | `'pooled'`, `'search'`, `'milp'`, `'pooledFellBack'`, `'notAttempted'` | strategy actually used |
| `status.raysPooled` | integer | rays supplied by the pooled completion and kept |
| `status.nPooledLPs` | integer | λ-space LPs solved (also counted in `nLPSolves`) |
| `status.nMilpSolves`, `.nMilpExchanges` | integers | MILPs solved and rays replaced (0 unless `'milp'`) |
| `status.globalMinimumCertified` | logical | true only in `'milp'` when a full pass of optimal MILPs found no improving exchange. Exact up to replacements whose coordinate along a ray is below 1e-3 per unit mass. Every MILP replacement is verified exactly on its support before use |

Existing fields keep their meaning: `basisNonzeros`, `maxRowSupport`, `raysFound`, `nLPSolves` (which includes the
λ-space LPs), `initialBasis*` (which still describe only the caller's vectors), and `sparseBasis`.

## Guarantees

- Every returned ray is non-negative, meets `status.acceptanceTarget` and raises the rank. Seed and pooled rays go
  through the same acceptance as supplied vectors.
- Kept `param.initialBasis` vectors come first, unchanged.
- Left and right modes are symmetric.
- **Reproduction**:
  - `lusolSeed = false, remainingDirections = 'search', sparseBasis = true` reproduces develop `1cf14bd32`
    bit for bit;
  - the same with `sparseBasis = false` reproduces the release before feature 20261114-235801.

## Help text

- OPTIONAL INPUT entries for every new param.
- OUTPUTS entries for every new status field.
- A NOTE: "CHANGE OF DEFAULT NUMERICAL BEHAVIOUR, November 2026, feature
  20261115-192306-greedy-lusol-sparse-basis". It gives the measured Recon3T and ecoli_core effect, the
  `sparseBasis` default change, and the reproduction settings.
