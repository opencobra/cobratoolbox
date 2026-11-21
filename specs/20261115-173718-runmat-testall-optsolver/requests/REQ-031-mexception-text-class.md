# REQ-031: MException identifier and message are char

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17).
To: matlab-interface-spec (specification, unless an approved spec already covers it), then RunMat.

## Where COBRA meets it

`test/runTestSuite.m` (`appendResultLine`) builds `[ME.identifier ': ' ME.message]`. In RunMat both properties are `string`, so this is a 1x3 string array; `char()` makes it 3 rows and `fprintf('%s')` interleaves them, so every recorded failure reason is unreadable. Observed: `class(ME.identifier)` and `class(ME.message)` are `string`.

Found with `runmat-4f6e0cb53` and probe overlays for REQ-018/028/029, in the first COBRA tests that run to
completion under RunMat (`results/runmat-testAll/probe-4f6e-subset5`). Reproducer: `results/20261115-runmat-testall-optsolver/probe/rc/req031/main.m` (RunMat-observed only).

## Behaviour to specify (observe in MATLAB)

- `class`, size of `ME.identifier`, `ME.message` for `error('A:b','m')`, `error('m')` (empty identifier: `''` 0x0 or 1x0?), `MException('A:b','x %d',1)`, and errors raised by builtins.
- `ME.stack` and `ME.cause` classes and sizes (with REQ-030).
