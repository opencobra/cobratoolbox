# REQ-033: num2str of a char input

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17).
To: matlab-interface-spec (specification, unless an approved spec already covers it), then RunMat.

## Where COBRA meets it

`testMapSolverStatus.m:185`: `num2str(code)` where `code` is sometimes a char status name (`'OPTIMAL'`). RunMat: `RunMat:num2str:InvalidInput: unsupported input type CharArray`.

Found with `runmat-4f6e0cb53` and probe overlays for REQ-018/028/029, in the first COBRA tests that run to
completion under RunMat (`results/runmat-testAll/probe-4f6e-subset5`). Reproducer: `results/20261115-runmat-testall-optsolver/probe/rc/req031/main.m` (RunMat-observed only).

## Behaviour to specify (observe in MATLAB)

- `num2str` of char row, char matrix, empty char, and string scalar; with a format or precision argument; of a cell (error id).
