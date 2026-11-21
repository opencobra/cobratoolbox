# REQ-011: sort rejects cell arrays of text

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat (approved spec: `specifications/sort/`)
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through this repository's own process and constitution.
- **Earlier record**: COBRA findings inbox `specs/20261104-134231-runmat-init-exploration/findings.md`, row X9.

## Observed in RunMat (RunMat 0.6.2, `dabf48a44` (branch `feature/clean-room-matlab-builtins`), release build against the system HDF5)

```
r = sort({'b','a','c'})
```
RunMat: `RunMat:sort:InvalidArgument`, "unsupported input type Cell".

## Effect on COBRA

Identifier lists (reactions, metabolites, genes) are sorted throughout the toolbox.

## Acceptance

`r` is `{'a','b','c'}` as the specification states.
