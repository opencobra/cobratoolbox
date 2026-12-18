# Quickstart: validating the fixes

Prerequisites: the worktree `fork-cobratoolbox-certify-witness-ci` with its submodule folders
linked to the main checkout; MATLAB only through `~/.local/bin/matlab-safe`.

1. Initialise without saving the path: `initCobraToolbox(false, 'agent')`, then probe each
   solver with `changeCobraSolver(name, type, 0, 1)` and set `SOLVERS.<name>.working`, then
   `changeCobraSolver('gurobi', 'all', 0)` (as CI).
2. Run by name from `test/`: `testCertifyFluxSigns`, `testCycleFreeFlux`,
   `testCheckModelProperties`. Expected after the fix: all pass.
3. `verification/trace_seed3.m`: the seed-3 witness is feasible.
4. `verification/margins.m`: one line per tolerance-based assertion with its worst value and
   tolerance; every worst value is at most half its tolerance.
5. `verification/coverage.m`: line coverage of `certifyFluxSigns` by its test.
6. `python3 test/known_defects.py --check`.
