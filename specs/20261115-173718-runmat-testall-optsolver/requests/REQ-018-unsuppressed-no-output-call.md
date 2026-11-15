# REQ-018: Calling a no-output function without a semicolon fails inside a function

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat (language behaviour; no builtin)
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through this repository's own process and constitution.
- **Earlier record**: COBRA findings inbox `specs/20261104-134231-runmat-init-exploration/findings.md`, row X23.

## Observed in RunMat (RunMat 0.6.2, `dabf48a44` (branch `feature/clean-room-matlab-builtins`), release build against the system HDF5)

```
% lib/noOutputHelper.m:  function noOutputHelper(x)  y = x + 1;  end
noOutputHelper(1)        % no semicolon, inside a try block of a script
```
RunMat: `RunMat:TooManyOutputs`, "semantic function noOutputHelper expected 0 outputs, got 1".

## Effect on COBRA

`initCobraToolbox` calls `editCobraToolboxPath(...)` without a semicolon.

## Acceptance

The call runs and displays nothing.
