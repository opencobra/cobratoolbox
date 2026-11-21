# REQ-022: An empty for-range runs once after break in a reused loop variable (functions only)

- **From**: The COBRA Toolbox, feature `20261115-173718-runmat-testall-optsolver` (RunMat test-suite harness).
- **Target**: RunMat (compiler / VM loop semantics)
- **Written**: 2026-11-16
- **Tracking**: the COBRA register `specs/20261115-173718-runmat-testall-optsolver/requests/README.md`.
- **Process**: please take this through this repository's own process and constitution.

## Observed in RunMat (consolidated build `feature/consolidated-cobra-repairs`, release, system HDF5)

`lib/rc.m`, called from a script that adds `lib` to the path:

```
function log = rc(dummy)
c = cell(2, 1);
c{1} = {'a'};
c{2} = cell(0, 0);
log = '';
for k = 1:2
    for i = length(c{k}):-1:1
        log = [log sprintf('k%d:i%d ', k, i)];
        break;
    end
    for i = 1:3, if i == 2, break; end, end
end
end
```

RunMat returns `'k1:i1 k2:i1 '`: on the second outer iteration the first inner loop runs once although its range
`0:-1:1` is empty. Removing either `break`, or the second loop over `i`, gives the expected `'k1:i1 '`. The same code
as a script (not a function) is correct.

## Requested

A `for` loop whose range is empty does not run its body, whatever earlier loops did with the same variable or with
`break`.

## Effect on COBRA

`initCobraToolbox` → `configEnvVars` (`src/base/solvers/init/configEnvVars.m:180-181`) loops
`for i = length(solverPaths{k, 2}):-1:1` with a `break`, and later reuses `i` in a loop with a `break`; for a solver
with no candidate folder the body runs and `tmpSolverPath{i}` fails with `RunMat:CellIndexOutOfBounds`. This is the
next start-up stop after REQ-005 and REQ-019.

## Acceptance

`rc(1)` returns `'k1:i1 '`.
