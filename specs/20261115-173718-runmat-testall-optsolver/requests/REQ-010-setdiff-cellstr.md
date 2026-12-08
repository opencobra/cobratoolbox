# REQ-010: setdiff rejects cell arrays of text

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat (approved spec: `specifications/setdiff/` in matlab-interface-spec)
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through this repository's own process and constitution.
- **Earlier record**: COBRA findings inbox `specs/20261104-134231-runmat-init-exploration/findings.md`, row X9, X24.

## Observed in RunMat (RunMat 0.6.2, `dabf48a44` (branch `feature/clean-room-matlab-builtins`), release build against the system HDF5)

```
r = setdiff({'b','a','c'}, {'a'})
```
RunMat: `RunMat:setdiff:UnsupportedInputType`, "unsupported input type Cell ... expected numeric or logical values".

## Effect on COBRA

`initCobraToolbox` (solver list), `changeCobraSolver`, `removeTempFiles` and many toolbox functions take set differences of identifier lists.

## Acceptance

`r` is the sorted cell `{'b','c'}`, as the specification states for text cells.
