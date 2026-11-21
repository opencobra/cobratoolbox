# REQ-036: calling a method with dot syntax on an object (ME.getReport())

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: matlab-interface-spec (unless covered), then RunMat.

`test/runTestSuite.m:107`: `trace = results(i).Error.getReport();` for every failed test. RunMat (`runmat-f043ad69f`):
`RunMat:error: Reference to non-existent field 'getReport'.` — and because this is outside the per-test `try`, it
ends the RunMat process after every failed test (514 restarts in a 630-test run). `getReport(ME)` works.
Reproducer: `results/20261115-runmat-testall-optsolver/probe/rc/common/seg/probeCommon.m` (last block).

Specify: `obj.method(args)` and `obj.method` for MException methods (`getReport`, `addCause`,
`throw`, `rethrow`) and, generally, for objects of a classdef with ordinary methods; through a struct field
(`s.ME.getReport()`) and an indexed element (`arr(2).method()`). Under the spec repo's §7.4 the report text is
informative; only that the call returns char is needed.

_Redacted 2026-11-19 by the COBRA coordinator: MATLAB-observed values removed (clean-room rule); expected behaviour reaches RunMat only through approved matlab-interface-spec specifications._
