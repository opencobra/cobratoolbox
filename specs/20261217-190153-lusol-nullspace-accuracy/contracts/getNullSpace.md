# Contract: getNullSpace, nullSpaceOperator

```matlab
[Z, rankS, residual] = getNullSpace(S, printLevel, param)
```
- Inputs 1–2 and outputs 1–2: unchanged.
- `param` optional (fields in data-model.md); absent or empty means defaults.
- Postcondition: `residual <= param.tol`, or a warning `getNullSpace:inaccurate` was raised (default), or an error with that identifier (`onInaccurate = 'error'`).
- Windows path: Z as now; residual computed and reported the same way; no LUSOL retries (no LUSOL there).

```matlab
nullS = nullSpaceOperator(S, scale, printLevel, lusolOptions)
```
- Inputs 1–3 and the output unchanged; `lusolOptions` optional, a `lusol_obj.luset()` structure whose fields override the defaults; absent means defaults plus the storage rule.
