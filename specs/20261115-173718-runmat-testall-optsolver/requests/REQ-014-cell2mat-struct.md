# REQ-014: cell2mat rejects struct elements

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat (approved spec: `specifications/cell2mat/`)
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through this repository's own process and constitution.
- **Earlier record**: COBRA findings inbox `specs/20261104-134231-runmat-init-exploration/findings.md`, row X20.

## Observed in RunMat (RunMat 0.6.2, `dabf48a44` (branch `feature/clean-room-matlab-builtins`), release build against the system HDF5)

```
c = {struct('a', 1); struct('a', 2)};
r = cell2mat(c)
```
RunMat: `RunMat:cell2mat:InvalidContents`, "unsupported cell element type: Struct".

## Effect on COBRA

`rdir` concatenates struct results this way.

## Acceptance

`r` is a 2x1 struct array.
