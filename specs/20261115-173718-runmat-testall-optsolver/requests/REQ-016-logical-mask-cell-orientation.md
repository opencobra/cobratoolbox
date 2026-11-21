# REQ-016: A logical mask on a 1xN cell gives a column

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat (approved spec: `specifications/subsref/`)
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through this repository's own process and constitution.
- **Earlier record**: COBRA findings inbox `specs/20261104-134231-runmat-init-exploration/findings.md`, row X21.

## Observed in RunMat (RunMat 0.6.2, `dabf48a44` (branch `feature/clean-room-matlab-builtins`), release build against the system HDF5)

```
c = {'x', 'y', 'z'};
r = c(logical([1 0 1]));
size(r)
```
RunMat: the result is 2x1, so horizontal concatenation with it fails.

## Effect on COBRA

`addCOBRABinaryPathToSystemPath` concatenates `[{binaryDir}, binnames([bindirs.isdir])]` during `initCobraToolbox`.

## Acceptance

`size(r)` is `[1 2]`: a logical mask on a row keeps a row, as the specification states.
