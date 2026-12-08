# REQ-023: Brace indexing with a logical mask is not supported

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: matlab-interface-spec (brace indexing / comma-separated lists, e.g. a revision of `subsref`), then RunMat
- **Written**: 2026-11-16
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through each repository's own process and constitution.

## Observed in RunMat (consolidated build `feature/consolidated-cobra-repairs`, release, system HDF5)

```
c = {'a', 'b', 'c'};
m = logical([1 0 1]);
x = {c{m}};          % RunMat: RunMat:CellIndexType, "Unsupported cell index type"
x = {c{[1 3]}};      % RunMat: 2 items (works)
```

## Requested

1. matlab-interface-spec: the approved `subsref` specification covers paren indexing only. Please specify brace
   indexing (`c{...}`) of cells: numeric, logical and colon indices, the comma-separated list it produces (count and
   order) in function-argument, concatenation and assignment contexts, and empty results.
2. RunMat: implement it from the approved specification.

## Effect on COBRA

`initCobraToolbox` (agent and RunMat modes) removes folders with `rmpath(pathEntries{isNewFolder})`, a brace index
with a logical mask (`initCobraToolbox.m:860`). This is the next start-up stop after REQ-022.

## Acceptance

The specification is approved and `{c{m}}` gives the two selected items in RunMat.
