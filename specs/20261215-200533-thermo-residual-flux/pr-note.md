# Pull request text

**Title**: findThermoConsistentFluxSubset: a flux below epsilon is not a thermodynamically feasible flux

## Summary

`findThermoConsistentFluxSubset` counted numerical residue of about 1e-6 as a nonzero flux, so a
reaction that can only run around a closed loop was reported as thermodynamically flux consistent.
The nonzero fluxes are now identified with `param.epsilon`. One function changes, by four lines.

## Defect

The function decides which reactions carry a nonzero thermodynamically feasible flux with
`solution.v > 0` and `solution.v < 0`. Its comment says `optCardThermo` has already set small fluxes
to zero. That does not hold when the repaired flux is accepted (`param.acceptRepairedFlux = 1`,
the default without forced internal reactions, and what `checkModelProperties` uses):
`solution.v` is then the flux repaired by `cycleFreeFlux`, which keeps values of about 1e-6 in loop
reactions, below `param.epsilon`. In the same case `optCardThermo` marks every stoichiometrically
consistent, unforced reaction as thermodynamically consistent. Together the two make a loop-only
reaction thermodynamically flux consistent. `optCardThermo` itself counts with
`abs(solution.v) >= param.epsilon`, which is why its log says "0.00% thermodynamically feasible
internal fluxes (after repair ...)" while the result says all of them.

## Impact

A wrong result without a warning. In the output of `checkModelProperties` the thermodynamically
flux consistent reactions could equal the flux consistent ones: the thermodynamic stage removed
nothing.

**Before**
```matlab
%boolean of fluxes that are non-zero (optCardThermo already sets small fluxes to zero)
nonZeroFwdFluxBool = solution.v > 0;
nonZeroRevFluxBool = solution.v < 0;
...
nonZeroFwdFluxBoolUnrepaired = solution.vUnrepaired > 0;
nonZeroRevFluxBoolUnrepaired = solution.vUnrepaired < 0;
```
**After**
```matlab
nonZeroFwdFluxBool = solution.v >= param.epsilon;
nonZeroRevFluxBool = solution.v <= -param.epsilon;
...
nonZeroFwdFluxBoolUnrepaired = solution.vUnrepaired >= param.epsilon;
nonZeroRevFluxBoolUnrepaired = solution.vUnrepaired <= -param.epsilon;
```

**Maths.** `param.epsilon` is the function's documented "smallest flux considered nonzero", and the
same value is passed to `optCardThermo`. No formulation changes; only where the line between zero
and nonzero is drawn when the result is read.

## What changes for users

- Six-reaction model with a path `EX_A -> R1 -> EX_D` and a loop `A -> B -> C -> A`: the three loop
  reactions were thermodynamically flux consistent; now they are not, for every seed tried (1 to 5).
  R1 and the exchanges are unchanged.
- Recon3D (`Recon3D_301`, `checkModelProperties(model, 0)`, gurobi 11.0.3, measured before this
  branch with the same two-line change): thermodynamically flux consistent reactions 8,836 to
  8,748; 84 flux consistent reactions are no longer thermodynamically flux consistent, mostly
  transport and fatty acid oxidation; reactions feasible in reverse 7,286 to 2,246.
- ecoli_core with seed 0: the same counts before and after (87, 66, 38, 12).
- No interface, option or output field changes.

## Test

A new section of `testCheckModelProperties.m` builds the loop model by hand and asserts, for three
random states, that the loop reactions are flux consistent and not thermodynamically flux
consistent, and that R1 is feasible forward only. It fails on `develop` and passes with the fix.
`findThermoConsistentFluxSubset` has no test file of its own yet (it is blocked in the test
back-fill), so the case is where the symptom shows.

## Not changed

- `optCardThermo` still returns the repaired flux with its residue. Setting it to zero there would
  also change `thermoKernel`, which has no test yet: a follow-up.
- The two known defects of this stage are as before: the counts vary between random states, and
  ecoli_core with `rng(2)` or `rng(5)` stops with an assignment error (now at line 646; the registry
  is regenerated).
- `tutorial_findThermoConsistentFluxSubset` stops at `driver_thermoModelLoad`, a script missing from
  the repository, before it reaches the function; not caused by this change.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
