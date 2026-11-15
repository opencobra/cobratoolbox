# REQ-004: Indexed assignment into a char array is not supported

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`, which marks
  this request met when the delivered change passes the re-test named under Acceptance.
- **Process**: please take this through this repository's own process and constitution. It is a request, not an
  approved feature.

## Observed in RunMat (RunMat 0.6.2, `dabf48a44` (branch `feature/clean-room-matlab-builtins`), release build against the system HDF5)

```
y = 'hello';
y(2) = 'a';            % RunMat:IndexAssignmentUnsupportedBase  "Index assignment only for tensors"
x = '';
x(1,1:3) = 'abc';      % RunMat:SliceNonTensor  "Slicing assignment only supported on tensors or string arrays"
```

## Specification

Approved: `specifications/subsasgn/` in matlab-interface-spec (v0.2.0, approved 2026-11-05) covers indexed
assignment into char arrays, including growth of a char array by two-subscript assignment (cases `char-linear`,
`char-2d`, `class-char-double`).

## Effect on COBRA

This stops `initCobraToolbox` under RunMat: `src/base/io/utilities/descFileRead.m` builds a char matrix row by row
with `exData(currentLine, 1:length(cdataElem)) = cdataElem`. Every test in the suite is therefore "not runnable"
(630 of 630 in the harness run of 2026-11-15).

## Acceptance

The two statements above behave as the `subsasgn` specification says; `initCobraToolbox(false, 'runmat')` passes
`getDefinedFieldProperties`.
