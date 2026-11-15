# REQ-005: strsplit does not treat the delimiter \t as a tab

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`, which marks
  this request met when the delivered change passes the re-test named under Acceptance.
- **Process**: please take this through this repository's own process and constitution. It is a request, not an
  approved feature.

## Observed in RunMat (RunMat 0.6.2, `dabf48a44` (branch `feature/clean-room-matlab-builtins`), release build against the system HDF5)

```
s = sprintf('a\tb\tc');
numel(strsplit(s, '\t'))                                  % RunMat: 1
numel(strsplit(s, sprintf('\t')))                         % RunMat: 3
numel(strsplit(s, '\t', 'CollapseDelimiters', false))     % RunMat: 1
```

## Specification

Approved: `specifications/strsplit/` in matlab-interface-spec, statements 2, 3 and 9: the delimiter given as the
two characters backslash-t splits at tab characters.

## Effect on COBRA

COBRA reads its tab-separated configuration files with `strsplit(line, '\t', ...)`
(`descFileRead.m`, among others), so the header is not split and `initCobraToolbox` stops.

## Acceptance

All three calls above give 3 pieces.
