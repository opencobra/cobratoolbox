# REQ-007: dir with a wildcard in a missing folder raises an error

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: matlab-interface-spec (new `dir` specification), then RunMat
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`, which marks
  this request met when the delivered change passes the re-test named under Acceptance.
- **Process**: please take this through this repository's own process and constitution. It is a request, not an
  approved feature.

## Observed in RunMat (RunMat 0.6.2, `dabf48a44` (branch `feature/clean-room-matlab-builtins`), release build against the system HDF5)

```
d = dir('/a/folder/that/does/not/exist/name.mex*');
% RunMat: error "dir: unable to enumerate matches for '...' (No such file or directory (os error 2))"
e = dir('/a/folder/that/does/not/exist/');
numel(e)               % RunMat: 0, no error
```

So a plain missing folder gives an empty result, while a wildcard pattern in a missing folder raises an error.

## Requested

1. matlab-interface-spec: a `dir` specification (none exists at the time of writing) that covers, among the usual
   forms, a pattern with a wildcard whose folder does not exist, a missing folder, and the fields and shape of an
   empty result. Please follow the repository's own observation and provenance process.
2. RunMat: implement `dir` from that specification once approved.

## Effect on COBRA

Code that looks for an optional file with `dir(fullfile(folder, 'name*'))` stops when the folder is absent.

## Acceptance

The specification is approved and RunMat follows it for these forms.
