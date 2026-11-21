# REQ-017: Growing a numeric matrix by a row with end+1 fails

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat (approved spec: `specifications/subsasgn/`; same builtin as REQ-004)
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through this repository's own process and constitution.
- **Earlier record**: COBRA findings inbox `specs/20261104-134231-runmat-init-exploration/findings.md`, row X11.

## Observed in RunMat (RunMat 0.6.2, `dabf48a44` (branch `feature/clean-room-matlab-builtins`), release build against the system HDF5)

```
m = zeros(0, 3);
m(end + 1, :) = [1 2 3]
```
RunMat: `RunMat:IndexOutOfBounds`.

## Effect on COBRA

`initCobraToolbox` builds its solver status table with `solverStatus(end + 1, :) = ...`.

## Acceptance

`m` is 1x3, as the `subsasgn` specification states for growth.
