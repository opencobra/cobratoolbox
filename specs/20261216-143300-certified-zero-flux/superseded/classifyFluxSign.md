# Contract: classifyFluxSign

```matlab
[fluxSign, info] = classifyFluxSign(v, model, param)
```

Inputs

- `v`: n × 1 flux vector.
- `model`: needs `S`, `lb`, `ub`; optional `b` (default 0), `C`, `d`, `dsense`.
- `param` (optional struct):
  - `.nonZeroRule`: `'perReaction'` (default) or `'scalar'`.
  - `.epsilon`: scalar threshold for `'scalar'` (default feasTol). Zero iff |v_j| ≤ epsilon.
  - `.zeroMargin`: margin m, τ = m · feasTol (default 10).
  - `.useCoupling`: include C rows in A (default true if `model.C` is present).

Outputs

- `fluxSign`: n × 1 double in {−1, 0, 1}.
- `info`: struct with `tau`, `eps` (n × 1), `zeroBool` (n × 1), `nRestored` (integer), `jointResidual` (‖A(:,Z) v_Z‖∞).

Guarantees ('perReaction')

1. If `fluxSign(j) == 0` then |v_j| ≤ eps_j and lb_j ≤ τ and ub_j ≥ −τ.
2. `info.jointResidual` ≤ τ.
3. If `fluxSign(j) ~= 0` then `fluxSign(j) == sign(v_j)` and v_j ≠ 0.
4. Deterministic; no solver calls.

Guarantees ('scalar'): `fluxSign = sign(v) .* (abs(v) > epsilon)`. With epsilon = 0 this equals `sign(v)`.

Errors: a non-finite `v` or a length mismatch gives an error with an identifier `COBRA:classifyFluxSign:*`.
