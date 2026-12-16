# Contract: `assertValidBasis` (local function of each greedy test)

Test-local, not public. Duplicated in `testGreedyExtremeRayBasis.m` and
`testGreedyExtremeRayBasisResume.m` (research R9).

```matlab
verdict = assertValidBasis(model, Zpos, status, param, label, checkExtreme, mustPass)
```

## Inputs

| Name | Meaning |
|---|---|
| `model` | the model passed to `greedyExtremeRayBasis` (`.S`, `.SConsistentRxnBool`) |
| `Zpos` | returned basis: `k x m` (left) or `n x k` (right) |
| `status` | returned status; `outcome` and `raysFound` are used |
| `param` | the param passed to `greedyExtremeRayBasis`; `leftRight` (default `'left'`) and `internalStoichiometriMatrixLeftNullspace` (default 0) are used |
| `label` | text naming the configuration, put in every failure message |
| `checkExtreme` | logical; true only when every ray comes from the LUSOL seed or the LP search (FR-005 = B) |
| `mustPass` | logical; true: assert each property (normal use). false: return the verdict without asserting (negative controls) |

## Output `verdict` (struct)

| Field | Meaning |
|---|---|
| `complete` | `strcmp(status.outcome, 'complete')` |
| `outcome` | `checkNullspaceBasis` outcome: `'valid'`, `'negative'`, `'rankDeficient'` or `'inaccurate'` |
| `countsMatch` | `rankB == nRays == nullity == status.raysFound` |
| `nonExtreme` | indices of rays that are not extreme (empty if `checkExtreme` is false) |
| `failed` | first property that failed: `''`, `'incomplete'`, `'negative'`, `'rankDeficient'`, `'inaccurate'`, `'count'` or `'nonExtreme'` |
| `message` | one sentence: `label`, the property, and `checkNullspaceBasis`'s message or the ray indices |

## Behaviour

- With `mustPass = true`, fails (`assert`) with `verdict.message` at the first failed property, in the
  order of `failed` above.
- Never calls `greedyExtremeRayBasis`; never changes its inputs; prints nothing.
- Extremality: for each ray `r` in left orientation on the operative matrix `Sop` (built as
  `checkNullspaceBasis` builds it), with `s = r > 0`, extreme iff `nnz(s) - rank(full(Sop(s, :))) == 1`.
