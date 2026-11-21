# REQ-012: unique rejects cell arrays of text

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat (approved spec: `specifications/unique/`)
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through this repository's own process and constitution.
- **Earlier record**: COBRA findings inbox `specs/20261104-134231-runmat-init-exploration/findings.md`, row X23.

## Observed in RunMat (RunMat 0.6.2, `dabf48a44` (branch `feature/clean-room-matlab-builtins`), release build against the system HDF5)

```
r = unique({'b','a','b'})
```
RunMat: `RunMat:unique:UnsupportedInputType`.

## Effect on COBRA

`editCobraToolboxPath` during `initCobraToolbox`, and identifier handling throughout the toolbox.

## Acceptance

`r` is `{'a','b'}` as the specification states.
