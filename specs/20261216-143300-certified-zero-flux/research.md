# Research: Certified zero entries in optimisation solutions

Sources:
- develop at 513df9744;
- the loop-residue measurement (spec Background);
- Fleming et al. 2023, "Cardinality optimization in constraint-based modelling: application to human metabolism" (Bioinformatics), and its supplement;
- the variationalKinetics exploration `specs/20261116-135322-harvey-bounds-feasibility/exploration.md`, which covers fastcc on the prepared Harvey model (taken to be the "issue 098" the maintainer referred to; there is no GitHub issue 98 in that repository);
- correspondence with the rFASTCORMICS developers about LP10 and fastcore scaling (summarised here; not copied).

Line numbers refer to develop.

## R1. Where the rule lives: one helper, called by the four `solveCobra*` interfaces

- **Decision**: a new function `src/base/solvers/zeroSolutionNoise.m` (the name is checked: no such file exists). It acts on the problem in the interface's own matrix form (`A`, `b`, `csense`, `lb`, `ub`, `c`, optional `F`, optional `vartype`) and on the primal vector x. It returns x with Z zeroed and a report (contracts/zeroSolutionNoise.md).
- **Call sites**, each once, after the solution is assembled and before return:
  - `solveCobraLP` (after the `deal` at lines 1575–1578);
  - `solveCobraQP` (before the objective recomputation at lines 1125–1176, so the existing recomputation then reflects the zeroed vector);
  - `solveCobraMILP` (lines 489–495, also updating `solution.cont`);
  - `solveCobraMIQP` (lines 332–337).
  - `cplex_direct` and `mps` paths that return no `full` vector are skipped (spec Edge Cases).
- **Rationale**:
  - Only the interface has the whole problem and the tolerances of the solve (`problemTypeParams.feasTol`, `.optTol`).
  - One helper gives one rule, which is what the maintainer asked for.
  - It applies after every solver branch (17 LP solver cases), so the result does not depend on the solver (Principle IV).
- **Alternatives rejected**:
  - Per-caller classification (the superseded `classifyFluxSign`): many call sites, many thresholds.
  - A solver option such as gurobi crossover: solver-specific, and it does not certify zeros.

## R2. The rule (FR-001, FR-002)

For a solution with stat 1, let x be the primal vector, f the objective (linear c'x, plus ½x'Fx for QP), and feasTol and optTol the values used for the solve.

1. **Candidates**: C = {j : x_j ≠ 0, vartype_j = 'C', lb_j ≤ 0 ≤ ub_j, |x_j| · a_j ≤ feasTol} (implementation clarification: bounds excluding zero are never overridden), where a_j = max_i |A_ij| (a_j = 1 for an all-zero column, so its test is |x_j| ≤ feasTol).
2. **Joint check** with Z = C: let Δ = −A(:,Z) x_Z. Accept if:
   - every 'E' row has |Δ_i| ≤ feasTol;
   - every 'L'/'G' row's violation after zeroing is ≤ max(feasTol, its violation before);
   - |f(x with x_Z = 0) − f(x)| ≤ optTol · max(1, |f(x)|).
3. **Restoration**: if the check fails, sort Z by decreasing e_j = max_i |A_ij x_j| (ties broken by index) and remove the largest-effect entries one at a time, updating Δ and the objective change incrementally, until the check holds. In the worst case this is O(|Z| · column nnz).
4. Return x with x_Z = 0, and the report: number zeroed, max |Δ| over 'E' rows, max increase in inequality violation, objective change, number restored.

- **Rationale**: this is exactly "the solver cannot tell it from zero". The zeroed point meets the same tolerances the solver promised for its own point. It does not loosen them, because each row may move by at most feasTol. It needs no margin.
  - The cardinality supplement §1.3.1 says entries of 1e-8 to 1e-6 can be *needed* to satisfy the constraints to feasTol. Step 2 keeps such entries, because zeroing them would move a row by more than feasTol.
- **Absolute, not scaled, residuals**: gurobi applies FeasibilityTol after its internal scaling. The rule uses absolute residuals, which is how toolbox tests check solutions (‖Sv − b‖∞ ≤ feasTol). On rows with large coefficients it is the more conservative test: it zeroes less.

## R3. Objective, slack, status and duals after zeroing (FR-003)

- **Objective**:
  - LP and MILP: set `solution.obj = obj_before + c'(x_new − x_old)`, which keeps whatever orientation the interface reports. Each interface reports c'x in the original sense; the tests assert `abs(solution.obj − c'*solution.full) ≤ optTol·max(1,|obj|)` for every solver they run (R8).
  - QP: the existing recomputation at lines 1125–1176 (`c'*x + 0.5*x'*F*x`, `objLinear`, `objQuadratic`) runs after the helper.
- **Slack**: `solveCobraLP` computes `s = b − A*x` when the solver gives none (lines 1555–1566). The helper call goes before that block, and when the solver did return a slack, it is recomputed as `b − A*x_new` for rows that are not 'E'.
- **Unchanged**: `stat` and `origStat`. Duals (`dual`, `rcost`) are not modified (spec Edge Cases); the help text says complementary slackness then holds to within the tolerances.
- **New field**: `solution.zeroNoise` (struct): `nZeroed`, `nRestored`, `maxEqualityChange`, `maxInequalityIncrease`, `objectiveChange`, `applied` (logical).

## R4. Parameter (FR-004)

- **Name and default**: `zeroNoise`, default 1, added to `valDef` in `src/base/solvers/param/getCobraSolverParams.m` and to the LP, QP, CLP, MILP and MIQP lists in `getCobraSolverParamsOptionsForType.m`.
- **Use**: read through `parseSolverParameters` as `problemTypeParams.zeroNoise`. It can be set per call (`solveCobraLP(LP, 'zeroNoise', 0)`) or globally (`changeCobraSolverParams('LP','zeroNoise',0)`).
- **Off**: develop's vectors exactly (SC-007).
- **CLP**: registering it lets `solveCobraCLP` (in variationalKinetics) read it (R11).

## R5. Exact zeros in `cycleFreeFlux` (FR-005 to FR-007)

- **Why the solver-layer rule is not enough here**: loop residue up to 5.1e-6 is a feasible, optimal answer of the regularised QP, so the solver-layer rule does not remove it. It also passes the candidate screen only when |x_j| · a_j ≤ feasTol = 1e-6, which it does not.
- **Decision**: after a regularised solution `v_qp` (stat 1 or 3), solve one LP. Its variables are `[v; x]` with x ≥ |v_int| and objective `min 1'x`. Its rows are:
  - Sv = b (`model_csense`);
  - Cv ≤ d if coupling is enforced;
  - the objective condition relaxed in the correct direction: `c0'v ≥ c0'v0 − feasTol·|c0'v0|` for max, `≤ c0'v0 + feasTol·|c0'v0|` for min.

  The bounds on v are those the QP used (v0 ± feasTol, the sign restrictions, the `relaxBounds` handling at lines 404–415). Internal entries with `v_qp_j == 0` after the solver-layer rule, or |v_qp_j| ≤ feasTol, are fixed with lb = ub = 0, except reactions whose bounds exclude zero.
- **Result**: the LP goes through `solveCobraLP`, so its output is itself cleaned by R2. Exactness comes from the bounds that fix entries to zero and from `min ‖v_int‖₁` with the exchanges pinned, which removes any remaining loop at the optimum.
- **Fallback (FR-006)**: return `v_qp` and always emit `warning('COBRA:cycleFreeFlux:exactZeroFallback', 'vector %d: %s', i, origStatText)`. Record it in the optional third output `exactZeroInfo` (1×k struct: `applied`, `stat`, `origStat`, `nFixedZero`, `residualSteadyState`, `maxBoundViolation`).
- **Retry before the fallback (2026-12-17, implementation deviation)**: if the exact-zero LP with the fixed zeros is not solved, the same LP is solved without them (exact steady state, the input's signs, basic solution); the fallback applies only if that also fails, and `exactZeroInfo.nFixedZero` is then 0. Found on Recon3D, where the regularised QP leaves |S v − b|∞ up to 7e-4, so its zeros are not attainable (verification/recon3d-diagnosis.md).
- **Parameter**: `param.exactZero` (default true) to switch it off (FR-007). For `approach = 'lp'` the step is skipped: that branch already returns a vertex, cleaned by R2.
- **Not fixed**: known defects 2 (the objective-condition direction in the existing rows) and 3 remain in the QP/LP rows and in the III-Defects registry. The exact-zero LP does not copy defect 2.

## R6. Thermo callers: exact tests and the split of `epsilon` (FR-008, FR-009) — answers maintainer item 3

- **What the paper says.** Supplement §1.3.1 sets the zero/nonzero threshold in sparse FBA to 1e-8, i.e. feasTol/100, because a threshold at feasTol is too stringent: entries between 1e-8 and 1e-6 can be necessary to satisfy the optimality conditions to within feasTol.
  - With R2 in place, no such threshold is needed. Entries the constraints need stay; noise becomes exactly 0. So "nonzero" becomes `v ~= 0`.
- **The roles of `param.epsilon` in `optCardThermo`**:
  1. **Which reactions can take part**: `lb < -ε`, `ub > ε` (lines 792–794, 968–970, 1110–1112, 1303–1305). This is a *modelling* test (can the reaction reach the imposed minimum ε?), not a noise test (analyze finding H1). Making it exact would put a reaction with bounds [0, 5e-6] in the forward class and set `bl = ε = 1e-5 > ub`, which is infeasible. Forced reactions (lb > 0 or ub < 0) are in none of the three classes by design and are handled by `forcedIntRxnBool` (`findThermoConsistentFluxSubset.m:108`). The Harvey sub-ε bounds (ub −7e-6; [−4.3e-6, −2.9e-6]) are of that forced kind, and they are exchanges anyway. **Decision**: unchanged. The consequence is recorded as a known limitation: internal reactions whose bounds cannot reach ε are never tested for thermodynamic consistency.
  2. **Imposed minimum flux of active reactions** (`bl = ε`, `bu = −ε`, `lbz = 2ε`): a modelling threshold. Kept as it is.
  3. **Minimum production of present metabolites** (`lbr = 1.1ε`): a modelling threshold. Kept.
  4. **Nonzero count after repair** (line 1524): becomes the certified sign of R14 (amendment 2), not `solution.v ~= 0`.

  The help text is corrected: `epsilon` is "the minimum flux imposed on active reactions and on the production of present metabolites", not a stopping criterion (line 77) and not the "smallest value considered non-zero" (line 408).
- **`findThermoConsistentFluxSubset`** (amendment 2): lines 470–476 use the certified signs of R14 on the cycle-free vector: forward where the sign is certified +1, reverse where certified −1. Undecided entries count as not shown consistent; they are returned as `model.thermoUndecidedRxnBool` and their count is printed at printLevel > 0. `param.certifySigns = false` restores `v > 0` / `v < 0`. PR #2742's change to `>= param.epsilon` is not needed.
- **Why exact `v ~= 0` was not enough** (amendment 2): the noise rule makes the *zero* class exact, but an entry that survives it may only be needed because the solver accepts violations up to feasTol. The witness argument (Hoffman's bound) says an exactly feasible flux exists within H·δ of a vector with residual δ; R14 evaluates that correction on the actual vector instead of the worst-case constant H.
- **`optCardThermo.m:1457`** (`abs(solution.v)>=0`, always true): left as it is. It only feeds a printed percentage, and that becomes meaningful once the vector is certified. Out of scope.
- **Follow-up (not here)**: the supplement's Problem 17 gives a dual certificate. For min ‖z‖₁ subject to Nz + Bw = 0 with internal bounds in {0, ±∞}, complementary slackness gives z_j ≠ 0 ⟺ s_j = 0, and then sign(z_j) = N_jᵀy. Forcing bounds are handled by relaxing each forcing bound to zero and checking that flux at least as large remains in the same direction. This answers how net-flux bounds enter a sign-pattern certificate (the earlier recommendation 3).

## R7. fastcc, LP7, LP10, findSparseMode (FR-014) — answers maintainer items 4 and 5

**Harvey (exploration E9–E14).**
- Fixes 3bec32e20 and 47766ffdc (fastcc's irreversible set taken after the flip; LP7 `allowNegative`) are in develop. Fixed fastcc runs on Harvey without an infeasible LP but did not finish in 2 h (2,344 reversible left).
- **Remaining wrong result.** A reaction whose bounds exclude zero but lie below `0.99·ε` never enters the support: `Diet_EX_vitd3[d]` ub −7.0e-6 and `Diet_EX_adpcbl[d]` [−4.3e-6, −2.9e-6], with ε = 1e-5. That is because LP7 rewards only |v_j| ≥ ε and support is `abs(v) >= 0.99*epsilon` (fastcc lines 122, 180). In a feasible model such reactions are nonzero in *every* steady state, so they are flux consistent by definition, yet fastcc reports them inconsistent.

**ε in fastcc has two roles.**
- A modelling threshold: LP7 imposes z_j ≤ ε, v_j ≥ z_j, and LP10 imposes core flux ≥ ε.
- A noise allowance: the factor 0.99 means 0.01·ε = 1e-6 absolute, whatever the column's coefficients.

**LP10 adaptive scaling** (testLP10 header):
- Fixed scaling multiplies b, lb, ub and ε by 1e4, which moves the threshold far above solver noise.
- Adaptive scaling sets the threshold to 10·min(v(K)), taken from the LP7 output, and does not scale. When min(v(K)) is near the noise level, the support test `abs(v) >= 0.99*epsilon` (findSparseMode line 71) admits noise.
- This matches the rFASTCORMICS developers' report: each sparse mode is reported optimal, yet their union is an inconsistent model (consistent outputs for 9 of 20 models with adaptive scaling, 20 of 20 with the fixed factor). Their own test also failed on the ill-scaled `ME_matrix_GlcAer_WT`.

**Decision (maintainer: "follow-up, coordinated, but mark as debt").** fastcc, LP7, LP10 and findSparseMode are not edited. Three known-defect entries go in the existing test headers (III-Defects format):
- `testFASTCC.m` gets a new "Known defects documented" section: the forced sub-ε reactions (wrong-result) and the absolute noise allowance (limitation).
- `testLP10.m`: adaptive scaling can put the support threshold at noise level (wrong-result).
- `testFindSparseMode.m`: support test `abs(v) >= 0.99*epsilon` (limitation).

Then regenerate `test/known-defects.md`.

**Follow-up note** `FD/follow-up-fastcc.md`, written for coordination with the rFASTCORMICS developers (who are working on an improved fastcc and on scaling):
- after this feature, solutions reaching fastcc are certified, so its 0.99 allowance can become exact;
- add reactions whose bounds exclude zero to the consistent set once one LP shows the model is feasible;
- decide support on the unscaled solution;
- check every fastcore output with fastcc;
- test with `ME_matrix_GlcAer_WT` and the 20-model set.

## R8. Tests (Principle III)

- **New `test/verifiedTests/base/testSolvers/testSolutionNoiseZeros.m`**: uses `prepareTest('needsLP', true)` with QP and MILP sections gated on available solvers. Each section loops over every available solver among gurobi, mosek and glpk.
  - **Construction**: take an LP with a known exact optimum x*. Hand the helper (directly) x* + δ, where δ is placed on entries that are free in the optimal face, within feasTol. This tests the rule deterministically, without depending on the solver leaving noise. Then run end-to-end solves through `solveCobraLP`/`QP`/`MILP` and assert the FR-001 conditions on whatever comes back.
  - **Sections**:
    - (a) noise entries become exactly 0;
    - (b) jointly needed small entries are kept (three entries of 0.6e-6 in one row, which together need 1.8e-6);
    - (c) bounds excluding zero are kept;
    - (d) integer variables are kept;
    - (e) `stat ≠ 1` is untouched;
    - (f) `zeroNoise = 0` gives the solver vector unchanged;
    - (g) `solution.obj` is consistent with `full`, `zeroNoise` report fields are present, and slack is recomputed;
    - (h) an inequality row moved into the interior is allowed, out of it is not.
- **`testCycleFreeFlux.m`**: loop section (9 sizes), forced section, fallback section (probe first, R9), `exactZero = false` section, two vectors at once, `relaxBounds = true`, and the `'lp'` approach. Update the coverage-exemption line numbers.
- **`testCheckModelProperties.m`**: loop section, seeds 1–5 (0 undecided); sub-ε bounds section documenting the FR-009 limitation; `certifySigns = false` section.
- **New `test/verifiedTests/analysis/testFBA/testCertifyFluxSigns.m`** (R14): e_coli_core vertex witnesses (gurobi, random objectives with fixed seeds) → 0 undecided, margins ≤ 1e-10; barrier without crossover → each certified entry's corrected vector meets `certTol` with the same sign, each undecided entry |v̂_j| ≤ feasTol (section skipped if gurobi absent); hand-built: forced by bounds, needed only through a violated row (undecided), coupling row active, rank-deficient support; errors for dimension mismatch.
- **New `test/verifiedTests/base/testSolvers/testBasicSolution.m`** (R15, R16): `solutionType` on every available LP solver; `basicSolution` = 1 with gurobi barrier + `Crossover` 0 → 'basic'; mosek → 'basic' and `basicSolution` = 0 → unchanged develop vector; pdco (if installed) → identified error; gurobi method labels for −1…5 and the `lpmethod` names.
- **No stored vectors** are compared.

## R9. The fallback case of `cycleFreeFlux`

The exact-zero LP is infeasible only if the QP needed its relaxations: the `r` slack (Sv + r = b, r ≥ 0) or the bounds. The probe is an input v0 off steady state by 1e-4 on one metabolite, in the direction r ≥ 0 can absorb. If no input triggers it, FR-006 is checked by reading the code, and this is listed in the receipt as unverified. There is no test hook in src.

## R10. testAll before and after (FR-011, SC-005)

- **How to run**: fast mode (`global CBT_TEST_MODE='fast'`, `COBRA_CI` unset, `runTestSuite()` called directly, `initCobraToolbox(false)`), R2026a, gurobi LP/QP/MILP/MIQP, mosek EP/CLP. This is the configuration of the 2026-07 baseline, about 28 min, with 11 failures known under R2026a.
- **Before**: on this branch before any src edit. **After**: once all edits are done.
- **Comparison**: per test, before → after. Every pass → fail transition is investigated:
  - if a test asserted on noise (e.g. `assert(v(j) ~= 0)` on a noise entry, or a stored vector containing noise), correct the assertion and record the reason;
  - otherwise it is a regression to fix before Gate 3.
- **Also record**: fail → pass transitions.

## R11. CLP via cross-repository request (FR-012)

- `solveCobraCLP` is in variationalKinetics (`src/matlab/solveCobraCLP/`), as REQ-003 already records.
- The request `REQ-004-solveCobraCLP-zero-noise.md` is written in that repository's `requests/from-cobratoolbox/`. Writing it is a file in another repository; committing there is the maintainer's call.
- **It asks**: apply R2 to the CLP solution, calling COBRA's `zeroSolutionNoise` for the linear rows, plus a cone check — after zeroing, each cone block satisfies membership to within feasTol (for the quadratic cone, ‖x_{2:k}‖ − x_1 ≤ feasTol; analogous for rotated, exponential and power cones). It reads `zeroNoise` from the CLP parameters.
- **Acceptance**: a CLP test with one noise entry outside the cones and one inside a cone.

## R12. Principle IV configuration audit

- **The helper**: pure sparse linear algebra, O(nnz(A)) plus restoration. It calls no solver. For QP, the objective change is computed exactly with one sparse product F·Δx.
- **The exact-zero LP in `cycleFreeFlux`**: gurobi through `solveCobraLP` with Method −1 (default, concurrent) and crossover on, so the solution is basic; FeasibilityTol and OptimalityTol 1e-6; presolve on. That presolve removes the columns fixed at zero. No override is needed, since exactness comes from the bounds. With other solvers, interior-point results are cleaned by R2.
- **Representative instances**: the loop model, e_coli_core, Recon3DModel_301 (FBA, 5 repeats, SC-006).
- **`basicSolution`** (R15): changes only crossover/basis-identification settings and the mosek solution choice, nothing else (tolerances, presolve, scaling stay). The exact-zero LP in `cycleFreeFlux` requests it; its problem is a sparse continuous LP whose columns fixed at zero are removed by presolve, so crossover is cheap. On ill-scaled models a crossover failure is reported, never escalated automatically (solver policy).
- **`certifyFluxSigns`**: sparse QR on the support columns; cost bounded by SC-008 (10% of one Recon3D FBA).
- **Cost**: one sparse column-max pass per solve. FVA (2n solves of one A) repeats it per solve. That cost is negligible against an LP solve, and SC-006 bounds it at 5%.

## R14. Certified signs: `certifyFluxSigns` (FR-016) — amendment 2

- **Decision**: a new function `src/analysis/FBA/certifyFluxSigns.m`, beside `optimizeCbModel` (it reasons about flux vectors of a model, not about a solver; Principle IX). Test `test/verifiedTests/analysis/testFBA/testCertifyFluxSigns.m`.
- **Signature**: `[signClass, margin, report] = certifyFluxSigns(model, v, param)`. `signClass` is int8 n × 1: 0 zero, +1, −1, and 2 for undecided (int8 has no NaN, so undecided gets its own code, documented in the help). `margin` is ε_j = |Δ_j| (0 for untouched entries, `Inf` for undecided). `report` has `residualBefore`, `residualAfter`, `nZero`, `nForward`, `nReverse`, `nUndecided`, `nForcedByBounds`.
- **Constraints used**: `model.S`, `model.b` (default 0), `model.csense` (default 'E'), `model.C`, `model.d`, `model.dsense` when present, `model.lb`, `model.ub`.
- **Algorithm**:
  1. Classes from bounds: lb_j > 0 → +1, ub_j < 0 → −1 (if v̂ meets them to feasTol; otherwise undecided). v̂_j == 0 → 0.
  2. Rows: all equality rows; inequality rows whose slack is ≤ feasTol in the violating direction (active or violated) are treated as equalities; others are left free, and checked after correction.
  3. Free set F: v̂_j ≠ 0 and both bound gaps > 0.
  4. Residual r of the rows in step 2. Least-norm Δ_F with A(:,F) Δ_F = −r by sparse QR (`qr` with the Q-less form on A(:,F)'), falling back to `lsqr` with tolerance 1e-14 when the factor fill exceeds a set limit. No optimisation solver.
     *Implementation note (2026-12-16):* implemented as regularised normal equations (A(:,F)A(:,F)' + μI, μ = 1e-12·max diagonal) with iterative refinement that stops when converged or stalled, falling back to `lsqminnorm` when the residual exceeds certTol. `lsqr` is not used: COBRA's `src/analysis/subspaces/lsqr/lsqr.m` shadows MATLAB's. `report.method` is 'normal', 'lsqminnorm' or 'none'.
  5. Accept: v = v̂ + Δ meets the step-2 rows to `certTol`, the step-2 free inequality rows and the bounds exactly (within `certTol`). If not, scale back is not attempted; the entries in F that touch the offending rows become undecided, and the others keep their result if the residual of their rows meets `certTol`.
  6. j ∈ F is certified sign(v̂_j) if |Δ_j| < |v̂_j|; else undecided. Nonzero entries outside F (no room inside a bound) are held fixed by the correction, so they are certified sign(v̂_j) when the correction is accepted.
- **`certTol`**: default 1e-9, i.e. three orders below the default feasTol and well above the roundoff measured at vertices (1e-13). A parameter.
- **Rationale**: per-reaction margin; measured undecided band 1e-12 to 4e-9 on barrier output and empty on vertices (spec Background). No solver call, so it is solver-independent and cheap.
- **Alternatives**: a fixed margin (100·feasTol: undecided band 1e-4, rejected by the maintainer); re-solving with tighter feasTol (solver-dependent, costly); the dual certificate of the cardinality supplement's Problem 17 (kept as a follow-up).
- **Order with loops**: loop flux is exactly feasible, so certification is only applied to cycle-free vectors (after R5).

## R15. Basic solutions on request (FR-017, FR-018, FR-019) — amendment 2

- **Decision**: solver parameter `basicSolution` (default 0), registered for LP only in `getCobraSolverParamsOptionsForType.m`, with `valDef.basicSolution = 0` in `getCobraSolverParams.m`.
- **Per interface when 1**:
  - gurobi: if the effective `Crossover` is 0, set it to −1 (automatic). Leave `Method` as requested. Basic if `resultgurobi.vbasis` is returned.
  - mosek: set `MSK_IPAR_INTPNT_BASIS` to `MSK_BI_ALWAYS`; pass a flag to `parseMskResult` to prefer `res.sol.bas` when it exists and is optimal. **Finding**: `parseMskResult.m:98–114` prefers `itr` over `bas` today, so mosek LP results in COBRA are interior-point solutions even though mosek computes a basis by default. With `basicSolution` = 0 this preference is unchanged (Principle II).
  - ibm_cplex / cplexlp / tomlab_cplex / cplex_direct: set barrier crossover to automatic if it was disabled (CPLEX `barrier.crossover` ≠ −1).
  - glpk, dqqMinos, quadMinos, lp_solve: simplex; already basic.
  - pdco, matlab (linprog), opti, optarrow, mosek_linprog, lindo, mps: `error('COBRA:solveCobraLP:basicSolutionUnavailable', ...)` naming the solver. `matlab`'s linprog dual-simplex could return a basic solution, but its interface does not report it; unknown → error rather than guess.
- **`solution.solutionType`** (FR-018), set after the solve from what was returned: gurobi 'basic' if `vbasis` present else 'interior' if Method 2 without crossover else 'unknown'; mosek 'basic'/'interior' by which solution `parseMskResult` used; simplex interfaces 'basic'; pdco 'interior'; others 'unknown'. QP/MILP/MIQP: 'unknown'.
- **`cycleFreeFlux`** (FR-019): the exact-zero LP passes `basicSolution` = 1 in its solver params. On `COBRA:solveCobraLP:basicSolutionUnavailable` it re-solves without it and sets `exactZeroInfo(i).basic = false`; otherwise `basic = strcmp(solution.solutionType,'basic')`.
- **Why not on by default**: crossover can take long or fail on large badly scaled LPs (ME models; solver policy: report, do not switch automatically), some uses want interior solutions, and SC-006 bounds the default overhead at 5%.
- **Alternatives**: crossover forced everywhere (rejected above); recomputing a basis in COBRA from the support (duplicates solver functionality).

## R16. Gurobi method labels (FR-020) — amendment 2

- **Finding**: `solveCobraLP.m:918–940` maps `param.Method` to `solution.lpmethod` with labels shifted by one (1 → 'primal simplex', 2 → 'dual simplex', 3 → 'barrier', 4 → 'concurrent', other → 'deterministic concurrent'), with no case 0 and no case 5, and it reads only `param.Method`, not a method set through `param.lpmethod` (mapped in `setGurobiParam.m:126–153`).
- **Decision**: read the effective `gurobiParam.Method` (default −1) and map with Gurobi's numbering: −1 'automatic', 0 'primal simplex', 1 'dual simplex', 2 'barrier', 3 'concurrent', 4 'deterministic concurrent', 5 'deterministic concurrent simplex'; any other value → 'unknown'. The label is the method requested, as now (Gurobi does not report which concurrent branch won through this interface).
- **Tested** in `testBasicSolution.m` (gurobi section): each Method and each `lpmethod` name gives the right label.
- **Other places**: `setGurobiParam.m` comments are already correct; no QP/MILP label mapping exists.

## R13. Relationship to PR opencobra#2742 (FR-015)

- PR #2742 changes `findThermoConsistentFluxSubset` lines 470–476 to `>= param.epsilon`. This feature keeps the exact tests and certifies v instead.
- If #2742 merges first, rebase: revert its threshold to the exact test and keep its loop-model test section, which is the same model as this feature's US3 test.
- Observation: `checkModelProperties` passes ε = 1e-5, above the measured residue maximum of 5.1e-6, which is why #2742's test passes. It passes by margin, not by construction.
