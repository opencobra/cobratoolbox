# Contract: greedyExtremeRayBasis interface changes

The signature is unchanged: `[Zpos, Z, status] = greedyExtremeRayBasis(model, param)`. All changes are
additive.

## New input

| Field | Type | Default | Meaning |
|---|---|---|---|
| `param.orthogonalBias` | logical scalar | `true` | When `true`, each random objective is biased toward the part of the nullspace not yet spanned by the rays held. The weight grows with the fraction of rays found. When `false`, the objectives, the random-stream consumption and the results are exactly those of the function before this feature. |

**Validation**: a non-logical scalar that is 0 or 1 is accepted, as other logical params in this file are.
Anything else raises `greedyExtremeRayBasis:invalidParam`, naming the field.

## New outputs (`status`)

Both fields are present on every call, including the early returns (`'emptyNullspace'`, `'badlyScaled'`,
`'missingField'`).

| Field | Type | Meaning |
|---|---|---|
| `status.nBiasedObjectives` | non-negative integer | Number of objectives drawn with a non-zero bias weight. It is 0 when the bias is off, was not initialised, or no ray was searched for. |
| `status.orthogonalBias` | char | `'on'`, `'off'` (`param.orthogonalBias = false`), or `'notInitialised'`. The last means the operative nullspace basis has more than `param.maxElementsForSpectrum` elements, or the call returned before the search. In that case the run is unbiased, and `status.message` is unchanged. |

## Unchanged guarantees (must still hold with the bias on)

- Every row of `Zpos` meets `status.acceptanceTarget`, and `Zpos >= 0`.
- `status.outcome`, `terminationReason`, `shortfallKind`, `raysExpected`, `attainableDimension` and every other
  documented field keep their meanings.
- Left and right modes are symmetric.
- **`initialBasis`**:
  - kept vectors are returned unchanged as the leading rows (in right mode, columns) and count as held rays
    for the bias;
  - no LP is solved if they are complete.
- `checkpointFile` behaviour is unchanged.
- The targeted objective, the sign retry and the `testHook` behaviour are unchanged.

## Help text

- Add a `param.orthogonalBias` entry in OPTIONAL INPUT, and entries for the two `status` fields in OUTPUTS.
- Add a NOTE paragraph, "CHANGE OF DEFAULT NUMERICAL BEHAVIOUR, November 2026, feature
  20261114-195926-greedy-orthogonal-directions". It states:
  - what changed;
  - that results for a given seed differ from earlier releases;
  - how to reproduce them (`param.orthogonalBias = false`);
  - the measured Recon3D effect.
