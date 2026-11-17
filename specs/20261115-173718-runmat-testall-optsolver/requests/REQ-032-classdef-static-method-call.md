# REQ-032: Calling a static method of a classdef class on the path

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17).
To: matlab-interface-spec (specification, unless an approved spec already covers it), then RunMat.

## Where COBRA meets it

`solveCobraLP.m:150`: `CobraSolverState.get()`, a `methods (Static)` function of `src/base/solvers/getSetSolver/CobraSolverState.m` (a `classdef` on the path). RunMat: `RunMat:UndefinedFunction: Undefined function: CobraSolverState.get`. Three of the five probed solver tests fail here (every `solveCobraLP` call).

Found with `runmat-4f6e0cb53` and probe overlays for REQ-018/028/029, in the first COBRA tests that run to
completion under RunMat (`results/runmat-testAll/probe-4f6e-subset5`). Reproducer: `results/20261115-runmat-testall-optsolver/probe/rc/req031/main.m` (RunMat-observed only).

## Behaviour to specify (observe in MATLAB)

- `ClassName.staticMethod(args)` and `ClassName.staticMethod` (no parentheses) for a classdef file on the path, from a script and from a function; with and without outputs.
- `ClassName.staticMethod` inside an anonymous function and in `onCleanup(@() ClassName.m(x))`.
- Precedence when a variable or a function shares the class name; error identifier for an unknown static method.
