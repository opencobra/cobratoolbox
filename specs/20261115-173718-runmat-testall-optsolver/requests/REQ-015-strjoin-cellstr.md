# REQ-015: strjoin rejects a cell array of char vectors

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat (approved spec: `specifications/strjoin/`)
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through this repository's own process and constitution.
- **Earlier record**: COBRA findings inbox `specs/20261104-134231-runmat-init-exploration/findings.md`, row X22.

## Observed in RunMat (RunMat 0.6.2, `dabf48a44` (branch `feature/clean-room-matlab-builtins`), release build against the system HDF5)

```
r = strjoin({'a', 'b'}, ':')
```
RunMat: "cannot convert to string array: Cell(...)" (no identifier).

## Effect on COBRA

About 100 files under `src/` call `strjoin`, including `addCOBRABinaryPathToSystemPath` during `initCobraToolbox`.

## Acceptance

`r` is the char row `'a:b'`.
