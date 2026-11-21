# REQ-030: where an uncaught error is reported, and the error stack

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17).
To: matlab-interface-spec (specification), then RunMat.

## Why COBRA needs it

Each new RunMat stop in COBRA's testAll is located by hand, because RunMat reports an error raised deep inside a
called function (for example `runTestSuite.m:98`, called from `testAll.m`, started with `run()` from a script) at
the top-level script, `harnessSegment.m:6:<byte offset>`, with a call stack that names only `testAll.m`. COBRA's
test runner also reads `ME.stack` and `ME.getReport()` to print each failure's trace (`runTestSuite.m:107`).

## Behaviour to specify (observe in MATLAB)

- `ME.stack` of an error raised in a function called from a function, from a script, and from a script started with
  `run`: fields (`file`, `name`, `line`), order (innermost first), and which frames appear (local functions,
  scripts, anonymous functions, `run`).
- The same after the error is caught and rethrown with `rethrow(ME)`, `throw(ME)`, `error(ME)`, and inside
  `catch ME` when a new error is raised.
- `ME.getReport()` (default and `'basic'`/`'extended'`) text structure for these cases; `MException.last`.
- What an uncaught error prints in `matlab -batch` (`Error using <name>` / `Error in <file> (line N)` lines).
