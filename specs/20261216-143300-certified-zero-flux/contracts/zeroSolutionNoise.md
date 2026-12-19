# Contract: zeroSolutionNoise

```matlab
[x, report] = zeroSolutionNoise(problem, x, feasTol, optTol)
```

**Inputs**
- `problem`: struct with `A` (sparse, m × n), `b`, `csense` (char, 'E'/'L'/'G'), `lb`, `ub`, `c`. Optional fields:
  - `F` (n × n; quadratic term ½x'Fx);
  - `vartype` (char, n × 1; default all 'C').
- `x`: n × 1 finite primal vector.
- `feasTol`, `optTol`: positive scalars, the tolerances of the solve.

**Outputs**
- `x`: the input vector with the noise set Z set to exactly 0 (research R2).
- `report`: struct with `applied` (true), `nZeroed`, `nRestored`, `maxEqualityChange`, `maxInequalityIncrease`, `objectiveChange` (change in c'x + ½x'Fx).

**Guarantees**
1. Only entries with vartype 'C', bounds admitting 0 (lb_j ≤ 0 ≤ ub_j), and |x_j|·a_j ≤ feasTol are zeroed.
2. Every 'E' row moves by at most feasTol. No 'L'/'G' row's violation exceeds max(feasTol, its violation before).
3. |objectiveChange| ≤ optTol · max(1, |c'x + ½x'Fx|).
4. Deterministic. No solver calls. Entries not zeroed are bit-identical to the input.

**Errors**: `COBRA:zeroSolutionNoise:dimension` for size mismatches; `COBRA:zeroSolutionNoise:nonFinite` for a non-finite x.

# Contract change: solveCobraLP, solveCobraQP, solveCobraMILP, solveCobraMIQP

- **New solver parameter** `zeroNoise` (default 1). It is registered for LP, QP, CLP, MILP and MIQP, and set per call or with `changeCobraSolverParams`.
- **When applied**: if `stat == 1` and `zeroNoise` is 1, `solution.full` is cleaned by `zeroSolutionNoise` with the solve's `feasTol` and `optTol`. MILP's `solution.cont` is updated to match.
- **Objective**: `solution.obj` matches the returned vector (LP/MILP: plus c'Δx; QP/MIQP: recomputed).
- **Slack**: `solution.slack` is recomputed where the interface returns one.
- **New field** `solution.zeroNoise` (the report, with `applied` false when the rule is not applied).
- **Unchanged**: `stat`, `origStat`, `dual`, `rcost`, `basis`.
- **`zeroNoise = 0`**: develop's behaviour.

# Contract change: cycleFreeFlux

```matlab
[Vthermo, thermoConsistentFluxBool, exactZeroInfo] = cycleFreeFlux(V0, C, model, SConsistentRxnBool, param)
```

- **New `param.exactZero`** (default true). With the regularised approach, it runs the exact-zero LP (research R5). It is skipped for `'lp'`.
- **Fallback**: the regularised result, `warning('COBRA:cycleFreeFlux:exactZeroFallback', ...)`, and `exactZeroInfo(i).applied = false`.
- **Retry before the fallback (2026-12-17, implementation deviation)**: if the exact-zero LP with the fixed zeros is not solved, the same LP is solved without them (exact steady state, the input's signs, basic solution); the fallback applies only if that also fails, and `exactZeroInfo.nFixedZero` is then 0. Found on Recon3D, where the regularised QP leaves |S v − b|∞ up to 7e-4, so its zeros are not attainable (verification/recon3d-diagnosis.md).
- **Third output**: optional, so two-output calls are unchanged.

# Contract change: optCardThermo, findThermoConsistentFluxSubset

- **Nonzero is certified** (amendment 2): the classes of `certifyFluxSigns` (contracts/certifyFluxSigns.md) on the cycle-free vector decide forward/reverse consistency; undecided counts as not shown consistent and is reported. `param.certifySigns = false` restores develop's `v > 0` / `v < 0`.
- **Bound tests** `lb < -epsilon`, `ub > epsilon`: unchanged (analyze H1).
- **`param.epsilon`**: the imposed minimum flux. Its default and its use in the formulation are unchanged; it no longer decides what is nonzero.

# Contract change: cycleFreeFlux (amendment 2)

- The exact-zero LP requests `basicSolution` = 1; `exactZeroInfo(i).basic` reports whether a basic solution was obtained (fallback without the request on `COBRA:solveCobraLP:basicSolutionUnavailable`).
