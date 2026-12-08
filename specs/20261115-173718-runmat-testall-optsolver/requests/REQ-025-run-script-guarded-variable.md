# REQ-025: A script run with run() cannot read a variable guarded by exist(..., 'var')

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat (and matlab-interface-spec if the behaviour needs a specification first)
- **Written**: 2026-11-16
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through each repository's own process and constitution.

## Observed in RunMat (consolidated build `feature/consolidated-cobra-repairs`, release, system HDF5)

`lib/guarded.m` (a script):
```
if exist('OPTIONAL_FLAG', 'var')
    flagValue = OPTIONAL_FLAG;
else
    flagValue = 0;
end
fprintf('%d\n', flagValue);
```
`main.m`: `run([pwd filesep 'lib' filesep 'guarded.m'])` fails before the script starts with
`RunMat:DynamicWorkspaceLower`, "run: lowering error: undefined variable 'OPTIONAL_FLAG'". Running `guarded.m` itself
with `runmat run` works (the earlier COBRA reproducer for this, D5, passed that way).

## Requested

A script executed through `run` (and, generally, any script) compiles when it reads a variable that is defined only
at run time, such as one guarded by `exist(name, 'var')`; the reference is resolved when executed.

## Effect on COBRA

`test/testAll.m` reads `PERFORMANCE_REPORT` inside such a guard; the COBRA harness starts `testAll` with `run` (as
COBRA's `runScriptFile` starts every test), so no test runs. Test scripts may use the same pattern.

## Acceptance

`main.m` prints 0.
