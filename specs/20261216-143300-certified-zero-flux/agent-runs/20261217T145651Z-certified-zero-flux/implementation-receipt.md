# Implementation receipt: certified zero flux

## Prompt

`/speckit-implement` (no arguments), after Gate 2 "Approve all 41 tasks (Recommended)", 2026-12-16. Later
instructions in the same run: "continue"; "restart after unexpected crash unrelated to your activities"; after the
T033 halt (Recon3D thermodynamic consistency 0 as applied): "do both fixes"; "do the closed network run again
fresh"; "agree to proposed fix but dont rerun" (closed-network guard); on PR opencobra#2742: "1 yes. 2. feasTol"
(correct the spec's description of #2742; keep the default `param.epsilon` at feasTol); "then pr".

## Final response

I opened draft PR [opencobra/cobratoolbox#2743](https://github.com/opencobra/cobratoolbox/pull/2743) from branch `20261216-143300-certified-zero-flux` into `develop`. It is one commit, 2711d1ed6, plus a second commit for the implementation receipt.

**Why it's a draft:** the Recon3D time limit (no more than 1.25 times develop) clearly fails. findThermoConsistentFluxSubset takes 740–1,675 s against 13 s on develop, and I haven't profiled why. The PR body says this right after its summary.

**Since your last instructions:**
- **#2742 in the spec:** spec.md now says that PR uses a default epsilon of feasTol·10. The spec and the PR description both say that a rebase onto #2742 keeps our default at `param.epsilon = feasTol`.
- **PR description:** the summary is now first, as the constitution requires. The testAll and Recon3D sections are filled in, with the closed-network result and the four fixes, and a "Not done" list ends it.
- **Tests:** after the last fixes, all 25 feature and nearby tests pass, including testCheckModelProperties with the new closed-network section (`verification/test-final.txt`).

**Left out of the commit:**
- CLAUDE.md and `.specify/feature.json`, which only point the agent at this feature.
- The two other spec folders in your working tree (sparse-conservation-completion and quantum-thermodynamics-exploration).
- The three testAll console logs, 4–10 MB each. They stay in `verification/` but aren't in the commit.

**Still open (also listed in the PR):**
- profile the Recon3D slowdown;
- check the 31 reactions lost on Recon3D with the loopless arbiter;
- rerun the full testAll on the final code;
- rerun the e_coli_core, loop-residue and switches-off comparisons, which predate the last fixes;
- T040, the quickstart check from start to finish, which I didn't run.

## Diff summary

Against develop 513df9744 (commit 2711d1ed6; 20 source and test files, 876 insertions, 261 deletions):

- New: `src/base/solvers/zeroSolutionNoise.m`, `src/analysis/FBA/certifyFluxSigns.m`; tests
  `testCertifyFluxSigns.m`, `testBasicSolution.m`, `testSolutionNoiseZeros.m`.
- Solver layer: `solveCobraLP/QP/MILP/MIQP.m` (zeroNoise), `solveCobraLP.m` (basicSolution, solutionType, gurobi
  lpmethod label), `parseMskResult.m`, `getCobraSolverParams.m`, `getCobraSolverParamsOptionsForType.m`.
- Thermo: `cycleFreeFlux.m` (exact-zero LP, retry, fallback, exactZeroInfo), `optCardThermo.m` and
  `findThermoConsistentFluxSubset.m` (certified signs, thermoUndecidedRxnBool, switches, reduced-model mapping by
  name, closed-network guard).
- Tests changed: testCycleFreeFlux, testCheckModelProperties (loop model, closed network, sub-epsilon,
  certifySigns), testParseSolverParameters, testGetCobraSolverParamsOptionsForType; known-defect headers in
  testFASTCC, testLP10, testFindSparseMode; `test/known-defects.md` regenerated.
- Spec Kit artifacts and evidence under `specs/20261216-143300-certified-zero-flux/`.

## Tests

- After the last edits: 25 tests PASSED (`verification/test-final.txt`).
- testAll fast mode, before the four Recon3D fixes: 1270 / 1239 passed / 29 skipped / 2 failed (testGet_py_path
  pre-existing; testParseSolverParameters, then fixed) against develop 1267 / 1237 / 29 / 1 (`testall-diff.md`).
- Recon3D: 10,569 thermodynamically consistent against 10,600, 31 lost, 0 gained; thermo step 1,675 s against 13.3 s:
  FAILS the time limit (SC, T033). FBA overhead within limit.
- Closed network: flux consistency equals the LUSOL nullspace support at every tolerance 1e-12 to 1e-4; the
  thermodynamic count was not measured (pre-existing infinite loop, now guarded; rerun declined).
- checkcode: no new messages (`checkcode-after.txt`; not regenerated after the last edits, which were checked by
  file).

## Unresolved issues

- Recon3D time limit fails; not profiled.
- 31 Recon3D reactions lost: not checked against a loopless arbiter.
- Full testAll, e_coli_core comparison, loop residue and sc007 not rerun after the last fixes; T040 not run.
- Deviations from tasks.md: certifyFluxSigns written before its test; comparison change in testCheckModelProperties
  section (c); parameter-list test updates; switch plumbing added during testAll; empty csense handling;
  reduced-model mapping by name (pre-existing removeRxns defect: a metabolite field is not subset when a model has
  as many reactions as metabolites); exact-zero retry; partial certification; certTol witness rule; toyB assertion
  change; closed-network guard (pre-existing infinite loop); testall-before run in two parts after a machine crash;
  checkModelProperties does not expose thermoUndecidedRxnBool.

## Other information

- Pre-existing defects found: `removeRxns` metabolite-field subsetting (above); the incentive loop of
  `findThermoConsistentFluxSubset` on a closed network (fixed here).
