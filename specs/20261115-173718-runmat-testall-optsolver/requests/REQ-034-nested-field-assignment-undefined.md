# REQ-034: Nested field assignment creating an undefined variable

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17).
To: matlab-interface-spec (specification, unless an approved spec already covers it), then RunMat.

## Where COBRA meets it

`testGetParamList.m:38`: `parameters.simplex.display.Cur = 1;` with `parameters` undefined (in a test script run with `run`). In the test RunMat raised `get: invalid argument: get: unsupported root property 'simplex'`; in a plain script `p.a.b.Cur = 1` raises `RunMat:UndefinedVariable: Undefined variable`.

Found with `runmat-4f6e0cb53` and probe overlays for REQ-018/028/029, in the first COBRA tests that run to
completion under RunMat (`results/runmat-testAll/probe-4f6e-subset5`). Reproducer: `results/20261115-runmat-testall-optsolver/probe/rc/req031/main.m` (RunMat-observed only).

## Behaviour to specify (observe in MATLAB)

- `x.a = v`, `x.a.b.c = v` with `x` undefined, in a script, a function, and a script started with `run`; class and nesting of the result.
- `x.a.b = v` when `x.a` exists and is a struct, a double (`[]` and non-empty), or a cell (error identifiers).
- Dynamic fields `x.(name).y = v` with `x` undefined.
