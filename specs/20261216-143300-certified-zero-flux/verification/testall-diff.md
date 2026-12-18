# T032 testAll before / after

MATLAB R2026a Update 3; LP, QP, MILP gurobi, CLP mosek; fast mode (`runTestAllFast.m`), one test per line in
`testall-<tag>-lines.tsv`.

| | tests | passed | skipped | failed | total time |
|---|---|---|---|---|---|
| before (develop 513df9744) | 1267 | 1237 | 29 | 1 | 4531 s |
| after (this feature) | 1270 | 1239 | 29 | 2 | 4484 s |

The before run was made in two parts because the machine crashed at test 934 (testGDLS);
`runTestAllFastResume.m` ran the remaining 334 tests (`testall-before-remaining.txt`).

## Transitions

| test | before | after | explanation |
|---|---|---|---|
| testCertifyFluxSigns | — | passed | new |
| testBasicSolution | — | passed | new |
| testSolutionNoiseZeros | — | passed | new |
| testParseSolverParameters | passed | **failed**, then fixed | the test pins the full LP and MILP parameter structures; the new parameters `zeroNoise` (LP, MILP) and `basicSolution` (LP) were missing from its expected structures. Expected structures extended with the documented defaults (1 and 0); rerun by name from the repository: PASSED (with testGetCobraSolverParamsOptionsForType, testGetCobraSolverParams, testChangeCobraSolverParams). Not rerun inside a full testAll. |

Unchanged failure: testGet_py_path (`py.sys.path` cannot be resolved; no Python configured), failing before and
after.

No test went from failed or skipped to passed, and no other test changed state.

## Test files changed by this feature

- testGetCobraSolverParamsOptionsForType, testParseSolverParameters: expected parameter lists and structures
  extended with the new parameters (a change of the documented interface, not of a result).
- testCycleFreeFlux (sections a–i), testCheckModelProperties (sections a–c): new sections.
- testFASTCC, testLP10, testFindSparseMode: known-defect entries in the header only.

## Timing of the tests that reach the changed code (s, before → after)

testCycleFreeFlux 7.2 → 8.1; testCheckModelProperties 8.9 → 15.8 (new sections: five seeds of the loop model and
two more calls); testFVA 39.6 → 36.8; testSolveCobraLP 12.4 → 11.7; testFBA 2.7 → 2.8. Over tests longer than 20 s
the largest after/before ratio is 1.11 (testMapKEGGID2Model, I/O).

## Note on the tree measured

The plumbing of `certifySigns` and `exactZero` through findThermoConsistentFluxSubset → optCardThermo →
cycleFreeFlux was added while this run was in progress (test ~38 of 1270). Under the default parameters it changes
nothing; sc007.txt verifies the switches with it in place.
