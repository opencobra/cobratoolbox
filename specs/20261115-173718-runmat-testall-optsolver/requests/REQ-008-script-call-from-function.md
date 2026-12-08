# REQ-008: A script on the path cannot be called from a function

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`, which marks
  this request met when the delivered change passes the re-test named under Acceptance.
- **Process**: please take this through this repository's own process and constitution. It is a request, not an
  approved feature.

## Observed in RunMat (RunMat 0.6.2, `dabf48a44` (branch `feature/clean-room-matlab-builtins`), release build against the system HDF5)

`lib/scriptWhere.m` (a script): `scriptVar = 42;`

`lib/callsScript.m`:
```
function v = callsScript(dummy)
scriptWhere;
v = scriptVar;
end
```
Calling `callsScript(1)` from a script that has added `lib` to the path fails with `RunMat:FunctionNameMismatch`:
"Function source '.../lib/scriptWhere.m' does not define 'scriptWhere'".

## Requested

Calling a script file by name from a function runs the script in the function's workspace. If this behaviour needs
a specification first, please route it through matlab-interface-spec as your process requires.

## Effect on COBRA

Several toolbox functions and tests call script files (for example parameter scripts) by name.

## Acceptance

`callsScript(1)` returns 42.
