# Implementation Plan: residual fluxes and thermodynamic consistency

**Branch**: `20261215-200533-thermo-residual-flux` | **Date**: 2026-12-15 | **Spec**: [spec.md](spec.md)
**Base**: `upstream/develop` at `25990cea6`. Own pull request to `opencobra/cobratoolbox:develop`.

## Design

- `src/analysis/thermo/findThermoConsistentFluxSubset/findThermoConsistentFluxSubset.m`, lines
  469 to 476: `solution.v > 0` becomes `solution.v >= param.epsilon`, `solution.v < 0` becomes
  `solution.v <= -param.epsilon`, and the same for `solution.vUnrepaired`; the comment says why.
  `optCardThermoParam = param` (line 307), so both functions use one epsilon, and `optCardThermo`
  already counts with `abs(solution.v) >= param.epsilon` (line 1524).
- `test/verifiedTests/reconstruction/testCheckModelProperties/testCheckModelProperties.m`: a new
  section with the hand-built loop model, three seeds, and the header updated.

- The default of `param.epsilon` becomes `feasTol*10` (was `feasTol`), in the code and the help. The
  same test section calls the function directly without `param.epsilon`. Measurements:
  `verification/epsilon.txt`.

## Constitution Check

- **I**: corrects a wrong result; the threshold is the function's own documented "smallest flux
  considered nonzero". **II**: no interface change; results change where they were wrong, stated in
  the pull request. **III**: test first (fails on the base, passes after), existing test still
  passes, registry regenerated. **IV**: no solver code. **V/VI**: two files, under this spec.
  **VII**: comment and code style of the file kept. **IX/X/XI**: nothing added.

Gate: **PASS**.

## Verification

1. Base code with the new test section: `testCheckModelProperties` fails at the loop assertion.
2. With the fix: it passes by name; the loop booleans for seeds 1 to 5.
3. The two known defects of the stage: ecoli_core with `rng(2)` and `rng(5)`, before and after.
4. `tutorial_findThermoConsistentFluxSubset` by name, before and after.
5. `checkcode` on both files; `known_defects.py --check`.
