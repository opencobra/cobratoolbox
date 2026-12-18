# Contract change: cycleFreeFlux

```matlab
[Vthermo, thermoConsistentFluxBool, polishInfo] = cycleFreeFlux(V0, C, model, SConsistentRxnBool, param)
```

- New optional output `polishInfo` (1 × k struct, fields in data-model.md). Two-output calls are unchanged.
- New `param.exactZero` (default **true**, approved behaviour change, FR-013). With the regularised approach, each vector gets the exact-zero LP (research R2). With the `'lp'` approach the step is skipped (`polished = false`, `stat = NaN`), because that approach already fixes zeros by bounds.
- New `param.zeroMargin` (default 10), passed to `classifyFluxSign`.
- `param.exactZero = false` reproduces develop's output.
- Fallback: polishing LP not solved → QP result returned, `polishInfo(i).polished = false`, a warning at printLevel ≥ 1, no error.
- `thermoConsistentFluxBool` keeps its definition `abs(v0 - v1) < eta`, applied to the returned v1.

# Contract change: findThermoConsistentFluxSubset, optCardThermo

- New `param.nonZeroRule` (`'perReaction'` default, `'scalar'`). `findThermoConsistentFluxSubset` passes it to `optCardThermo`. `findThermoConsistentFluxSubset` also passes `param.exactZero` (default true) through `optCardThermo` to `cycleFreeFlux`.
- `'scalar'` uses `param.epsilon` as the threshold (|v| > epsilon); epsilon = 0 reproduces develop.
- The uses of `param.epsilon` in the optimisation formulations are unchanged.
