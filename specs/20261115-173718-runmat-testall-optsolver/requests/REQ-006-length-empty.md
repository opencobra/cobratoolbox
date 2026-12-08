# REQ-006: length of an empty array is not 0

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`, which marks
  this request met when the delivered change passes the re-test named under Acceptance.
- **Process**: please take this through this repository's own process and constitution. It is a request, not an
  approved feature.

## Observed in RunMat (RunMat 0.6.2, `dabf48a44` (branch `feature/clean-room-matlab-builtins`), release build against the system HDF5)

```
length(cell(1,0))      % RunMat: 1
length(zeros(1,0))     % RunMat: 1
length(zeros(3,0))     % RunMat: 3
length('')             % RunMat: 1
```

## Specification

Approved: `specifications/length/` in matlab-interface-spec, statement 2: any array with a dimension of size zero
has length 0 (cases `cell-1x0`, `double-3x0x2`, `char-empty`, and others).

## Effect on COBRA

`for k = 1:length(x)` loops over empty lists run once with an index that does not exist. In
`initCobraToolbox` (via `configEnvVars`) this gives `RunMat:IndexOutOfBounds`; the same pattern is in hundreds of
toolbox files.

## Acceptance

The four calls above give 0, as the specification says.
