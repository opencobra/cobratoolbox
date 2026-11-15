# Contract: greedyExtremeRayBasis additions (feature 20261114-235801)

The signature is unchanged: `[Zpos, Z, status] = greedyExtremeRayBasis(model, param)`. Everything below is
additive.

## New optional inputs

| Field | Type | Default | Meaning |
|---|---|---|---|
| `param.sparseBasis` | logical scalar | `true` | Aim for the sparsest basis: anchored construction and the exchange pass. `false` reproduces earlier releases exactly. Any value other than a logical or numeric 0/1 scalar raises `greedyExtremeRayBasis:invalidParam` |
| `param.sparseExchangeAttempts` | non-negative integer | `10` | Anchored LPs tried per large ray in the exchange pass. 0 disables the pass and keeps the construction |

## New status fields (present on EVERY return path, including early returns)

| Field | Values | Meaning |
|---|---|---|
| `status.sparseBasis` | `'on'`, `'off'`, `'cutShort'`, `'notAttempted'` | Whether the aim ran. `'cutShort'` means `maxTime` stopped the exchange pass, and the basis is still verified. `'notAttempted'` is for early returns |
| `status.basisNonzeros` | non-negative integer | `nnz(Zpos)` of the returned basis |
| `status.maxRowSupport` | non-negative integer | the largest number of non-zeros in a ray of the returned basis (0 if empty) |
| `status.nAnchoredObjectives` | non-negative integer | anchored LPs solved, in construction and exchange |
| `status.nExchanges` | non-negative integer | rays replaced by a sparser one in the exchange pass |

## Guarantees (unchanged)

- Every returned ray meets `status.acceptanceTarget`, and `Zpos >= 0`.
- `outcome`, `terminationReason`, `shortfallKind`, `raysFound`, `raysExpected` and every documented field keep
  their meaning.
- `nLPSolves` counts every LP, including the anchored ones.
- Left and right modes are symmetric.
- Kept `initialBasis` vectors are the leading rows, unchanged, and are never exchanged.
- The checkpoint holds the largest verified basis. After an exchange it holds the exchanged basis.

## Help text

- OPTIONAL INPUT entries for both params.
- OUTPUTS entries for the five fields.
- A NOTE, "CHANGE OF DEFAULT NUMERICAL BEHAVIOUR, November 2026, feature
  20261114-235801-sparse-left-nullspace-basis", with the measured Recon3D and Harvey effect.
