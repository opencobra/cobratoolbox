# REQ-002: mfilename inside a function reports the running script

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat (implementation), after the `mfilename` specification in matlab-interface-spec is approved
- **Written**: 2026-11-15
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`, which marks
  this request met when the delivered change passes the re-test named under Acceptance.
- **Process**: please take this through this repository's own process and constitution. It is a request, not an
  approved feature.

## Observed in RunMat (RunMat 0.6.2, `dabf48a44` (branch `feature/clean-room-matlab-builtins`), release build against the system HDF5)

A function file on the search path calls `mfilename('fullpath')`. When a script started with `runmat run` calls
that function, the result is the path of the script, not of the function file.

Reproducer (two files; run `runmat run probeMfilename.m` in the folder holding `probeMfilename.m`):

`lib/whereAmI.m`:
```
function p = whereAmI(dummy)
p = mfilename('fullpath');
end
```
`probeMfilename.m`:
```
addpath([pwd filesep 'lib']);
fprintf('script mfilename=[%s]\n', mfilename('fullpath'));
fprintf('in function   =[%s]\n', whereAmI(1));
```
Both lines print the path of `probeMfilename`. Also observed: the result is a string, not a char row, and the
option argument is matched ignoring case and surrounding spaces.

## Specification

`specifications/mfilename/` in matlab-interface-spec, branch `n17-mfilename` (`c567d72`), status draft at the time
of writing. Please implement from that specification once it is approved.

## Effect on COBRA

The toolbox finds its own root with `mfilename` in places; any code that does so under RunMat adds the wrong folders.

## Acceptance

The reproducer's second line names `lib/whereAmI`; the specification's cases pass.
