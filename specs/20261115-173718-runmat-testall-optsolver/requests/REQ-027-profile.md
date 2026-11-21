# REQ-027: profile is not defined

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: matlab-interface-spec (new `profile` specification), then RunMat
- **Written**: 2026-11-16
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through each repository's own process and constitution.

## Observed in RunMat (binary `runmat-239542528`)

`profile on` fails with `RunMat:UndefinedFunction`, "Undefined function: profile".

## Requested

1. matlab-interface-spec: a `profile` specification covering at least the forms COBRA's test runner uses:
   `profile on`, `profile off`, `profile clear`, `profile('status')`, and `p = profile('info')` (the fields of the
   result and their shapes, e.g. `FunctionTable` with per-function `FunctionName`, `FileName`, `NumCalls`,
   `TotalTime`, and the line-level data COBRA's coverage step reads), including `profile('info')` when the
   profiler has not been started.
2. RunMat: implement them from the approved specification (a RunMat profiler that fills the specified fields).

## Effect on COBRA

`test/testAll.m` starts the profiler (`profile on`, line 109) before running the suite, and its optional
performance and coverage reports read `profile('info')`. Under RunMat no test runs.

## Acceptance

The specification is approved, `profile on` / `profile off` run, and `profile('info')` returns the specified
structure.
