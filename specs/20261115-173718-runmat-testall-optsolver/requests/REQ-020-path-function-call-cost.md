# REQ-020: Each call to a function on a long search path costs about 0.45 s

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat (runtime performance; no MATLAB behaviour is at stake, so no specification is needed)
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through this repository's own process and constitution.

## Observed in RunMat (consolidated build `feature/consolidated-cobra-repairs`, release, system HDF5)

One function file (`columnVector.m`, three lines of code) called 200 times in a loop:

| Search path | First call | Next 200 calls |
|---|---|---|
| 1 folder (the function's own) | 0.13 s | 0.34 s |
| 976 folders (`addpath(genpath(...))` of the toolbox's `src`, `test`, `tutorials`, `papers`, `binary`) | 0.55 s | 89.42 s |

A builtin (`strrep`) called 2000 times costs 0.11 s with 1 folder and 0.73 s with 976 folders, so the cost is in
resolving or loading a path function on every call, not in the call itself.

Reproducer: `addpath(genpath(<a tree with about 1000 folders>)); tic; for k = 1:200, v = columnVector([1 2 3]); end; toc`
with any small function file on that path.

## Requested

A call to a function file on the search path costs about the same whatever the length of the path once the function
has been resolved (resolution cached and invalidated when the path or the file changes).

## Effect on COBRA

`initCobraToolbox` adds about 1000 folders; afterwards every toolbox function call pays this cost, so start-up runs
for many minutes inside its first file reader and `testAll` (630 tests) would take days.

## Acceptance

The 200 calls above take under 1 s with the 976-folder path.
