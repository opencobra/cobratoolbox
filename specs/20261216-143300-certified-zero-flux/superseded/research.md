# Research: Certified zero flux entries

All findings come from reading develop at 513df9744 and from the measurement in spec.md (loop model, R2026a, gurobi). Line numbers refer to develop.

## R1. Where the residue is made and where zero is decided

- **Decision**: Fix the residue in `cycleFreeFlux` (`computeCycleFreeFluxVector`, regularised branch, lines 360–530). Apply the per-reaction rule at three classification points:
  - `findThermoConsistentFluxSubset.m:470–476` (forward and reverse, repaired and unrepaired);
  - `optCardThermo.m:1524` (`nonZeroFluxBool = abs(solution.v)>=param.epsilon`).
- **Rationale**: The call chain is: `checkModelProperties` → `findThermoConsistentFluxSubset` → `optCardThermo` → `checkThermoFeasibility` (`checkThermoFeasibility.m:95`) → `cycleFreeFlux`. With `acceptRepairedFlux = 1`, `optCardThermo` replaces `solution.v` with `vThermo`. It also builds `solution.p` from `vThermo ~= 0`, an exact test that exact zeros make correct. `optCardThermo.m:1457` (`abs(solution.v)>=0`) is always true and is left alone: out of scope, and harmless.
- **Alternatives rejected**:
  - Making `'lp'` the default. Its help text says "prone to infeasibility due to numerical issues". Known defect 2 in `testCycleFreeFlux` makes it infeasible for min-sense objectives with a positive value. The driver already falls back from `'lp'` to `'regularised'` on error.
  - Thresholding only. Loop flux lies in null(S), so no S-derived threshold detects it (spec Background).

## R2. The exact-zero ("polishing") LP

- **Decision**: After a regularised solution `v_qp` with stat 1 or 3, build one LP with the variables of the `'lp'` formulation, `[v; x]` (x ≥ |v_int|), objective `min 1'x`, and:
  - **steady state**: S v = b. This is the hard version: it has no `r` slack.
  - **coupling**: C v ≤ d, only when `enforceCoupling` is set.
  - **objective condition**: with c0 ≠ 0, the condition is relaxed in the correct direction: `c0'v ≥ c0'v0 − feasTol·|c0'v0|` for max, and `≤ c0'v0 + feasTol·|c0'v0|` for min. Known defect 2 tightens the condition for min-sense; the polishing LP does not copy it. Fixing the existing QP/LP rows stays out of scope (III-Defects registry).
  - **bounds on v**: the same bounds the regularised QP used, i.e. v0 ± feasTol, with sign restrictions from v0 and the `relaxBounds` handling at lines 409–415.
  - **off-support entries**: fixed with lb = ub = 0.
- **Candidate support**: an entry is in the support if:
  - it is exchange (not `SConsistentRxnBool`), or
  - its bounds exclude zero, or
  - `classifyFluxSign` (R4) leaves it nonzero, with A = [S; C_enforced].
- **Rationale**:
  - The zeros come from the bounds, so they are exact with any LP solver and do not depend on getting a vertex.
  - `min ‖v_int‖₁` with the exchanges pinned removes any loop that remains inside the support, because a loop raises the 1-norm.
  - Reusing the QP bounds keeps the problem feasible whenever `v_qp` with its off-support entries zeroed is feasible, which the joint check of R4 makes likely.
- **On failure**: if the LP is not solved (stat ∉ {1, 3}), return `v_qp` unchanged, set `info.polished = false` with the solver status, and print a warning at printLevel ≥ 1. That warning is visible, not suppressed (VII-B), and the function does not error.
- **Alternatives**:
  - Crossover on the QP. That is solver-specific (Principle IV) and gives no guarantee about which entries are zero.
  - Iterated support shrinking. Not needed: one LP removes loops at optimality.

## R3. Final residuals and tolerance τ

- **Decision**: One tolerance, τ = margin·feasTol with margin = 10 (= `eta`). It is used for:
  - the per-reaction rule;
  - the joint check;
  - the test assertions on residuals (absolute ∞-norm).
- **Rationale**: With absolute residuals, eps_j = τ / max_i |A_ij| is exactly the largest |v_j| whose removal moves any row by at most τ. That makes the joint check consistent with the per-entry rule. Gurobi's feasTol of 1e-6 applies after internal scaling, so absolute residuals can exceed 1e-6 on rows with large coefficients. A margin of 10 covers this on the test models.
- **Spec amendment**: the spec said "row-scaled … ≤ feasTol", which contradicted the margin. The spec was amended at plan time; see its Clarifications section.

## R4. Per-reaction rule: `classifyFluxSign`

- **Decision**: New function `src/analysis/thermo/thermoFBA/classifyFluxSign.m`. Its contract is in contracts/classifyFluxSign.md.
- **Rules**:
  - eps_j = τ / max_i |A_ij|. For an all-zero column, eps_j = τ.
  - candidate zero set Z = {j : |v_j| ≤ eps_j, and lb_j ≤ τ, and ub_j ≥ −τ}.
  - joint check: ‖A(:,Z) v_Z‖∞ ≤ τ. If it fails, restore entries of Z to nonzero in decreasing order of max_i |A_ij v_j| until it holds. In practice Z is small, so this is a loop with incremental residual updates.
- **Scalar rule** (`param.nonZeroRule = 'scalar'`): zero iff |v_j| ≤ `param.epsilon`. With epsilon = 0 this reproduces develop's `v > 0` / `v < 0`. Since PR #2742 uses `>=`, the two differ only when |v_j| equals epsilon exactly.
- **Why an explicit switch**: `checkModelProperties.m:458` always sets `epsilon = 10·feasTol`. Inferring the scalar rule from whether epsilon is present would switch the fix off for the main caller.
- **Placement**: next to `cycleFreeFlux` (thermoFBA), since both thermo callers use it. Checked: the name is not already used anywhere in the repository.

## R5. Parameters and interface (Principle II, FR-013)

- **`cycleFreeFlux`**:
  - `param.exactZero` (default true);
  - `param.zeroMargin` (default 10);
  - new optional third output `polishInfo` (1×k struct). Existing two-output calls are unchanged.
- **`findThermoConsistentFluxSubset` and `optCardThermo`**: `param.nonZeroRule ∈ {'perReaction' (default), 'scalar'}`. `findThermoConsistentFluxSubset` passes it down to `optCardThermo`, and passes `exactZero` to `cycleFreeFlux` through `cycleFreeFluxParam`.
- **Unchanged**: the uses of `param.epsilon` inside the optimisation formulations (`optCardThermo` lines 787–826 and others).
- **Help text**: all three functions document the behaviour change and how to get the old behaviour back.

## R6. Tests (Principle III)

- **`testCycleFreeFlux.m`**:
  - Loop-model section: 9 input loop sizes. Assert loop entries `== 0` (exact zero is a discrete property), R1 > τ, ‖Sv − b‖∞ ≤ τ, and bounds within τ.
  - Forced section: LOOP1 lb = 0.5. Assert LOOP1 ≥ 0.5 − τ and the loop is not removed below its forcing.
  - Fallback section: an input flux whose polishing LP is infeasible (the candidate is an input off steady state by more than 2·feasTol, which the QP absorbs in `r` but the hard LP cannot). Assert `polishInfo.polished == false` and that the output equals the unpolished output of the same call with `exactZero = false`. If such an input cannot be built, record the evidence and decide at implementation time. There is no test hook in src.
  - `exactZero = false` section: the output keeps the residue. This documents the old behaviour.
  - Update the header's coverage-exemption line numbers, which shift with the edit.
- **`testCheckModelProperties.m`**: loop-model section, seeds 1–5. LOOP1–3 not thermo-consistent and R1 consistent. Also assert the same with `nonZeroRule = 'scalar'` and epsilon = 0, which shows the result does not come from a threshold. Same model as PR #2742; see R8.
- **New `test/verifiedTests/analysis/testThermo/testClassifyFluxSign.m`**:
  - large and small coefficient columns;
  - an all-zero column;
  - bounds that exclude zero;
  - a joint-check failure that forces restoration;
  - scalar rule with epsilon = 0 against `sign(v)`.
  - It needs no solver (pure linear algebra).
- **No stored vectors** are compared anywhere.

## R7. Principle IV configuration audit (polishing LP)

- **Problem profile**: (n + p) variables and (m + clt + 1 + 2p) rows, sparse, with continuous variables only. For Recon3D, n ≈ 10600 and p ≈ 8000.
- **Interface**: `solveCobraLP`, using the tolerances from `getCobraSolverParams('LP', …)`: feasTol 1e-6 and optTol 1e-6.
- **gurobi** (`solveCobraLP.m:823ff`):
  - Method is left at its default of −1 (automatic, concurrent for LP), with crossover on, so the result is a basic solution.
  - FeasibilityTol and OptimalityTol are 1e-6. Presolve is on by default, which is right here because fixed zero columns are removed by presolve.
  - No override is needed. The zeros come from the bounds (R2), so even a barrier result without crossover keeps the off-support zeros exact.
- **Other solvers**: work through the same interface. Interior-point solvers (e.g. pdco) may leave loop residue of order optTol *inside* the support, but the off-support zeros stay exact.
- **Record**: the gurobi version and status strings go in the verification logs.

## R8. Relationship to PR opencobra#2742

- **The PR** (farid-zare, unmerged) changes the same lines as R1's classification points, plus a test section in `testCheckModelProperties.m` that uses the same loop model.
- **If #2742 merges first**: rebase. Its scalar threshold becomes the `'scalar'` rule, its test stays, and this feature changes the default to `'perReaction'` together with exact zeros.
- **If this feature merges first**: #2742's threshold is superseded. Its known-defects updates and tutorial note are unaffected.
- **Where this is stated**: in the PR description (FR-012).
- **Observation**: `checkModelProperties` passes epsilon = 1e-5, which is above the measured residue maximum of 5.1e-6. That is why #2742's test passes there. It passes by margin, not by construction.

## R9. Performance (SC-004)

- **Cost**: one extra LP per flux vector, per `optCardThermo` iteration. The polishing LP is no larger than the `'lp'` formulation and is usually smaller after presolve.
- **Check**: measure Recon3D `findThermoConsistentFluxSubset` before and after (`checkModelProperties` path); the run time may rise by at most 25%. If it rises by more, report it at Gate 3 and do not hide it.
