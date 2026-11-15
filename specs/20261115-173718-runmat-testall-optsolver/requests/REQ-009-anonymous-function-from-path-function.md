# REQ-009: An anonymous function made in a path function cannot be called

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`, which marks
  this request met when the delivered change passes the re-test named under Acceptance.
- **Process**: please take this through this repository's own process and constitution. It is a request, not an
  approved feature.

## Observed in RunMat (RunMat 0.6.2, `dabf48a44` (branch `feature/clean-room-matlab-builtins`), release build against the system HDF5)

`lib/makeAnon.m`:
```
function f = makeAnon(k)
f = @(x) x + k;
end
```
From a script that has added `lib` to the path: `g = makeAnon(2); g(1)` fails with
`RunMat:UndefinedSemanticFunction`: "Undefined semantic function: 2".

## Requested

An anonymous function created inside a function on the search path, and returned from it, can be called later and
keeps the values it captured. If this needs a specification first, please route it as your process requires.

## Effect on COBRA

Toolbox functions return function handles (objective and constraint functions, parsers' validators) that the caller
evaluates later.

## Acceptance

`g(1)` returns 3.
