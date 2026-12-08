# REQ-013: arrayfun rejects struct arrays

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat (approved spec: `specifications/arrayfun/`)
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through this repository's own process and constitution.
- **Earlier record**: COBRA findings inbox `specs/20261104-134231-runmat-init-exploration/findings.md`, row X19.

## Observed in RunMat (RunMat 0.6.2, `dabf48a44` (branch `feature/clean-room-matlab-builtins`), release build against the system HDF5)

```
s = struct('a', {1, 2});
r = arrayfun(@(x) x.a * 2, s)
```
RunMat: `RunMat:arrayfun:InvalidInput`, "unsupported input type StructArray".

## Effect on COBRA

`rdir` (file discovery used by the test runner) and other toolbox code map over struct arrays.

## Acceptance

`r` is `[2 4]`.
