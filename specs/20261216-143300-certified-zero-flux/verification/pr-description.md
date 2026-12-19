# Certified zero flux: one noise rule in the solver layer, exact zeros in cycleFreeFlux, certified signs

A flux entry is now zero, certified nonzero, or undecided, instead of being compared with a scalar epsilon.
Solver noise is returned as exact zeros by one rule in `solveCobraLP/QP/MILP/MIQP`. `cycleFreeFlux` removes loop
residue exactly. `findThermoConsistentFluxSubset` counts a direction only when its sign is certified by an exactly
feasible flux. On the loop model of PR opencobra#2742, the loop reactions are no longer reported thermodynamically
consistent, for every seed, without relying on a threshold.

**Draft: one success criterion fails.** On Recon3D `findThermoConsistentFluxSubset` takes 740 to 1,675 s
against 13 s on develop (the limit was 1.25 times); the cause is not yet profiled (see Evidence).

Spec Kit feature `specs/20261216-143300-certified-zero-flux` (spec, plan, research, contracts, tasks, evidence in
`verification/`).

## Why

Whether a flux is zero was decided by a scalar threshold in each caller (`v > 0`, `abs(v) >= epsilon`,
`0.99*epsilon`), at the same scale as solver noise. The visible failure is the loop model of PR opencobra#2742
(exchanges EX_A, EX_D; path R1: A -> D; closed loop A -> B -> C -> A): the regularised `cycleFreeFlux` left loop
flux of 4.7e-7 to 5.1e-6, so `checkModelProperties` reported the three loop reactions thermodynamically consistent
for every random seed.

This PR decides zero once, in the solver layer, and decides nonzero per reaction by a certificate.

## What changes

Three classes for each entry of a flux vector:

- **zero**: exactly 0. Solver noise is returned as exact zeros by one rule applied in `solveCobraLP`,
  `solveCobraQP`, `solveCobraMILP` and `solveCobraMIQP` (`zeroSolutionNoise`, new): an entry of an optimal solution
  is set to 0 when its variable is continuous, its bounds include zero, its largest effect on any row is within
  feasTol (|x_j|·max_i|A_ij| ≤ feasTol), and zeroing the whole set jointly keeps every equality row within feasTol,
  no inequality worse than before (or feasTol), and the objective within optTol. A bound that excludes zero is never
  overridden.
- **certified nonzero (±1)**: `certifyFluxSigns` (new) constructs an exactly feasible flux (a witness, rows and
  bounds to 1e-9) with the same sign pattern, by a least-norm correction on the support. The per-reaction margin
  |Δ_j| < |v_j| replaces a global threshold. Reactions whose bounds exclude zero are certified by their bounds.
- **undecided**: neither; reported, never silently counted.

On a gurobi vertex the classes coincide with the signs of v: Recon3DModel_301 FBA, 0 undecided, largest margin
1.4e-12, certification 3.3 ms (2.6% of the FBA solve; `certify-cost.txt`).

`cycleFreeFlux`: after the regularised QP, one LP fixes to zero every internal flux within feasTol of zero (unless
its bounds exclude zero), minimises the one-norm of the rest and requests a basic solution, so loop residue is
removed exactly. If that LP is not solved, the regularised result is returned with the warning
`COBRA:cycleFreeFlux:exactZeroFallback` (inputs off steady state by 1e-4 trigger it; `fallback-probe.txt`). New
optional third output `exactZeroInfo`.

`findThermoConsistentFluxSubset` and `optCardThermo` decide forward and reverse from the certified signs; reactions
left undecided are returned as `model.thermoUndecidedRxnBool`. `epsilon` remains a modelling threshold (the minimum
flux imposed on active reactions); it no longer decides what is nonzero.

Basic solutions: new LP parameter `basicSolution` (default 0) and output `solution.solutionType`
('basic' | 'interior' | 'unknown'). gurobi and cplex keep crossover on, mosek returns its basic solution, simplex
solvers are unchanged, other solvers error with `COBRA:solveCobraLP:basicSolutionUnavailable`. Finding: mosek LP
results were interior-point solutions by default, because `parseMskResult` prefers the interior solution; that
default is unchanged.

gurobi method label: `solution.lpmethod` was '' for every method; it now names the method requested
(automatic, primal simplex, dual simplex, barrier, concurrent, deterministic concurrent, deterministic concurrent
simplex), read from the effective gurobi `Method`.

## Behaviour changes and switches (Principle II)

| Change | Default | Restore the old behaviour |
|---|---|---|
| noise returned as exact zeros (LP, QP, MILP, MIQP) | on | `zeroNoise` 0 (`changeCobraSolverParams` or name-value) |
| exact-zero LP in `cycleFreeFlux` | on | `param.exactZero = false` (also through `findThermoConsistentFluxSubset` / `optCardThermo`) |
| certified signs in the thermo callers | on | `param.certifySigns = false` |
| basic solution on request | off | — |
| gurobi `lpmethod` label | fixed | — |

With all switches off, the results equal develop's exactly: `findThermoConsistentFluxSubset` on e_coli_core and on
the loop model (seeds 1-5), and the e_coli_core FBA vectors from gurobi and mosek (`sc007.txt`).

## Relationship to PR opencobra#2742

#2742 changes `findThermoConsistentFluxSubset` from `v > 0` to `v >= param.epsilon`, and raises the default
epsilon from feasTol to feasTol·10. Its test passes because epsilon = 1e-5 is above the residue (up to 6.7e-6 by
its own measurement; feasTol·5 gives the right result on 1 seed of 5): by margin, not by construction. On Recon3D
it shows the same drop in reverse directions as this PR (7,286 to 2,246 there, 7,475 to 2,063 here), so that drop
is develop counting loop residue. This PR removes the residue at its source (exact zeros in `cycleFreeFlux`) and certifies the signs,
so the threshold is not needed. If #2742 merges first, this PR rebases onto it, reverts its threshold to the exact
test, keeps its loop-model test, and keeps the default `param.epsilon` at feasTol: here epsilon is only the
minimum flux imposed on active reactions and no longer decides what is nonzero.

## Evidence

Loop residue left by `cycleFreeFlux` on the loop model, input loop flux L (`loop-residue-*.txt`):

| L | 0 | 1e-8 | 1e-6 | 1e-4 | 1e-3 | 5e-3 | 1e-2 | 1 | 100 |
|---|---|---|---|---|---|---|---|---|---|
| before (regularised) | 0 | 4.7e-7 | 6.7e-7 | 2.6e-6 | 5.1e-6 | 2.0e-6 | 1.3e-6 | 1.9e-6 | 2.7e-6 |
| after (regularised) | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

Loop model, `checkModelProperties`, seeds 1-5: before, all six reactions thermodynamically consistent; after,
EX_A, EX_D and R1 only, with 0 undecided.

e_coli_core (`ecoli-diff.md`): FBA vectors identical. Thermodynamic consistency is a randomised search whose count
on develop already ranges from 61 to 74 over seeds 0-9. Over those seeds, against a loopless-FBA arbiter (MILP,
per reaction): no false positive before or after; of the 87 loopless-feasible reactions, develop reports 79 and
this PR 84 (ENO and PGM, core glycolysis, are never reported by develop and always now). FBP is feasible but no
longer reported in these seeds (develop counted futile-cycle residue through it); an incompleteness of the
randomised search, listed here as a known effect.

testAll, fast mode, R2026a Update 3, gurobi (`testall-diff.md`): 1270 tests, 1239 passed, 29 skipped, 2 failed,
against 1267 / 1237 / 29 / 1 on develop. The failures are testGet_py_path (no Python configured, failing on develop
too) and testParseSolverParameters (it pins the parameter structures; extended with `zeroNoise` and `basicSolution`,
then passed). This testAll ran before the four fixes made after the first Recon3D run (below); the feature and
neighbour tests were rerun after them (`test-final.txt`).

Recon3DModel_301 `checkModelProperties`, rng(0), gurobi (`recon3d-after.txt`, `recon3d-diagnosis.md`):

| | thermodynamically consistent | forward | reverse | undecided | time of the thermo step |
|---|---|---|---|---|---|
| develop | 10,600 | 8,421 | 7,475 | — | 13.3 s |
| this PR | 10,569 | 7,708 | 2,063 | 0 | 1,675 s (load 58; 740 to 965 s in unloaded runs) |

31 reactions are lost and none gained. The drop in reverse directions matches #2742's (develop counted loop
residue). Whether the 31 lost reactions are feasible has not yet been checked against a loopless arbiter. The
slowdown comes from more iterations (about 30 against 7; the first cycle-free flux has 6,171 nonzeros against
10,078) and a higher cost per iteration; not yet profiled. FBA overhead: median solve 0.129 s against 0.126 s
(`solver-overhead-after.txt`).

The first Recon3D run of this branch reported 0 consistent reactions. Four fixes followed (`recon3d-diagnosis.md`):
the exact-zero LP in `cycleFreeFlux` retries without the fixed zeros before falling back; `certifyFluxSigns`
certifies the reactions it can when some rows cannot be satisfied, and does not certify a witness entry below
certTol after column scaling; `findThermoConsistentFluxSubset` maps the reduced model's fields by name (a
pre-existing `removeRxns` defect leaves a metabolite field unsubset when a model has as many reactions as
metabolites).

Closed network (exchanges fixed to 0, `closed-check-*.txt`): with internal reactions reversible, the flux
consistent set equals the support of a LUSOL nullspace basis exactly, at every support tolerance from 1e-12 to
1e-4. The thermodynamic part never ended on develop or this branch: a pre-existing infinite loop in the incentive
selection of `findThermoConsistentFluxSubset`, which waits for an exchange reaction that a closed network does not
have. Fixed here, with a closed-network section in `testCheckModelProperties` (no reaction thermodynamically
consistent).

## Debt recorded, not fixed here

- fastcc, LP10, findSparseMode: forced sub-epsilon reactions never consistent, absolute noise allowance, adaptive
  scaling at noise level. Known-defect entries in `testFASTCC`, `testLP10`, `testFindSparseMode`
  (`test/known-defects.md`: 1037 -> 1041); proposal in `follow-up-fastcc.md`, for coordination with the rFASTCORMICS
  developers.
- `solveCobraCLP` lives in variationalKinetics: request `REQ-004-solveCobraCLP-zero-noise.md` written there.
- Pre-existing, found on the way: mosek reports the dual optimality condition of `solveCobraQP` not satisfied
  (residual 2) on a maximising QP; unchanged by this PR.

## Not done

- Recon3D time (above): fails the success criterion; not profiled.
- The 31 reactions lost on Recon3D: not checked against a loopless arbiter.
- testAll not rerun after the last fixes (feature and neighbour tests were).
- e_coli_core comparisons (`ecoli-*`), loop residue and `sc007` were measured before the last fixes.
