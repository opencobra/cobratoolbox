# Feature Specification: Certified zero entries in optimisation solutions

**Feature Branch**: `20261216-143300-certified-zero-flux`

**Created**: 2026-12-16 (re-scoped the same day; see Clarifications)

**Status**: Draft (amendment 2, 2026-12-16: certified signs, basic solutions, gurobi method labels)

**Input**: User description: "Decide which flux entries are truly zero after cycleFreeFlux and in findThermoConsistentFluxSubset by certificate and per-entry tolerance, not one scalar epsilon." Re-scoped by the maintainer: "At the solveCobraLP level (and same for other optimisation types) when a solution contains an entry which could be noise because the solver cannot specify whether it is zero or not, then set those entries to zero. Then all other dependent functions would just use [an exact] nonzero [test]."

## Background

**The motivating defect.**
- Thermodynamic flux consistency (`findThermoConsistentFluxSubset` → `optCardThermo` → `checkThermoFeasibility` → `cycleFreeFlux`, reached from `checkModelProperties`) reports a reaction as thermodynamically feasible when it is nonzero in a flux vector that `cycleFreeFlux` has repaired.
- On develop the test is `v > 0` / `v < 0`. Unmerged PR opencobra#2742 changes it to `|v| >= param.epsilon` and (commit 8a42590a9, 2026-12-17) raises the default epsilon to feasTol·10.
- Measured on that PR's loop model (exchanges EX_A, EX_D; path R1: A→D; closed loop A→B→C→A), R2026a, gurobi, holding the path flux at 1:

| Loop flux given to cycleFreeFlux | Left by `'regularised'` (default) | Left by `'lp'` |
|---|---|---|
| 0 | 0 | 0 |
| 1e-8 | 4.7e-7 | 0 |
| 1e-6 | 6.7e-7 | 0 |
| 1e-4 | 2.6e-6 | 0 |
| 1e-3 | 5.1e-6 | 0 |
| 1 | 1.9e-6 | 0 |
| 100 | 2.7e-6 | 0 |

- The default repair leaves loop flux of 0.5–5 × feasTol. Loop flux lies in null(S), so it cannot be told apart from real flux by any threshold; it has to be removed where it is made.

**The general problem.**
- Across the toolbox, "is this entry zero?" is decided by scalar thresholds set near the solver tolerance: `param.epsilon` in the thermo functions, `0.99*epsilon` in fastcc and findSparseMode, and others.
- Such thresholds are wrong in both directions:
  - The cardinality-optimisation supplement (Fleming et al., Bioinformatics 2023, §1.3.1) notes that entries between 1e-8 and 1e-6 can be *necessary* to satisfy the constraints to feasTol, so a threshold at feasTol is too stringent.
  - Noise above a threshold set below feasTol is counted as real.
- Which entries are noise depends on each entry's coefficients and on the constraints jointly, which is information only the solver interface holds in one place.

**The one rule.**
- An entry x_j of a solution is *noise* when the solution with x_j (and the other noise entries) set to zero is accepted by the same tolerances the solver was asked to meet: feasible to feasTol and optimal to optTol.
- The solver cannot tell such an entry apart from zero, so the toolbox reports it as zero.
- Downstream code can then use an exact test (`x ~= 0`) wherever it means "nonzero".
- Thresholds that are part of a model (a minimum flux imposed as a constraint) are a different thing and stay.

**Zero, nonzero and undecided (amendment 2).**
- "Not noise" does not mean "nonzero". An entry that survives the noise rule may only exist because the solver accepts constraint violations up to feasTol. Claiming that a reaction *can carry flux* needs a certificate: an exactly feasible flux (to roundoff) with that entry nonzero and of the same sign.
- The certificate is per reaction. Given a returned flux v̂ with residual r, compute the least-norm correction Δ, allowed only on v̂'s support and only on entries with room inside their bounds, that makes v̂ + Δ exactly feasible. Reaction j is certified nonzero, with sign(v̂_j), if |Δ_j| < |v̂_j| and v̂ + Δ meets the bounds. Its margin is ε_j = |Δ_j|. Otherwise it is *undecided*.
- Measured on e_coli_core (gurobi, random objectives, 3 trials each):

| Witness | ‖S v̂‖∞ | Per-reaction margin ε_j | Undecided entries |
|---|---|---|---|
| Vertex (simplex or crossover) | ~1e-13 | at most 7e-14 | 0 of 22–35 nonzeros |
| Barrier without crossover | ~1e-9 | at most 1e-8, median ~3e-10 | 4–6 of ~86, each with \|v̂_j\| ≤ 4e-9 |

- A fixed margin such as 100·feasTol would leave an undecided band of 1e-4; the per-reaction margin leaves 1e-8 at worst, and nothing at a vertex.
- Vertices are what make the certificate sharp. Most COBRA LP solvers return vertices by default (gurobi, cplex, glpk, dqqMinos). mosek computes a basic solution but `parseMskResult` returns the interior-point one by preference; pdco has no basis. Nothing tells the caller which kind it received. QP solutions are not vertices in general, so crossover is not available for the regularised QP in `cycleFreeFlux`; the exact-zero LP after it is where a vertex is requested.

## Clarifications

### Session 2026-12-16

- Q: Should the certified-zero changes be on by default (Principle II)? → A: Default on, documented. This applies to every behaviour change in this feature: noise zeroing in the solver layer, exact zeros in `cycleFreeFlux`, and exact nonzero tests in the thermo callers.
- Re-scope (maintainer, after analyze): one rule in the solver layer replaces the per-caller zero rule that was the earlier US3 (`classifyFluxSign`). Exact zeros in `cycleFreeFlux` stay.
- Q: Default of solver-level noise zeroing across the toolbox? → A: "On by default everywhere, including solveCobraCLP." `solveCobraCLP` lives in the variationalKinetics repository, so its part is a cross-repository request (FR-012).
- Q: fastcc, LP7, LP10 (same threshold problem)? → A: "Follow-up, coordinated with the rFASTCORMICS developers, but mark as debt." They are not edited here; their defects are recorded in the known-defects registry (FR-014).
- Analyze finding H1 (2026-12-16): `optCardThermo`'s bound tests `lb < -epsilon`, `ub > epsilon` are a modelling test (can the reaction reach the imposed minimum?), not a noise test. Making them exact would set `bl = epsilon > ub` for a reaction with bounds such as [0, 5e-6], which makes the problem infeasible. So they stay. Sub-epsilon reactions are recorded as a known limitation instead. The Harvey reactions with sub-epsilon bounds have ub < 0, so they are forced reactions and are handled separately.
- Amendment 2 (maintainer, after Gate 2): "epsilon in optCardThermo is really a modelling threshold but it is meant so that any nonzero flux is true. If non-zero is now defined differently, then how to reliably define nonzero?" → Nonzero is certified per reaction by an exact witness (`certifyFluxSigns`), giving three classes: zero, certified nonzero (with sign), undecided. Exact `v ~= 0` tests are no longer used to claim flux. "100*feasTol leaves too large an undecided range. can we not make it reaction specific?" → yes: the margin is per reaction (ε_j = |Δ_j|). "should we also ensure that the solvers use crossover when the result is going to be used in a situation where it matters?" → yes, by request, not globally: a solver-neutral `basicSolution` parameter (off by default) and a reported `solution.solutionType`; the certifying callers request it. "yes amend spec and also fix the method labelling for gurobi" → FR-020. Gate 2's approval is superseded by this amendment and must be given again.
- Superseded: the plan-time amendment about a scalar `nonZeroRule` and a margin τ = 10·feasTol. Under the one rule the tolerance is the solve's own feasTol and optTol, and callers use exact tests.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Solutions report solver noise as exact zeros (Priority: P1)

A modeller solves any LP, QP, MILP or MIQP through the toolbox. Every entry of the returned primal solution that the solver's tolerances cannot tell apart from zero is exactly zero. The objective value, slacks and status are consistent with the returned vector, and the solution reports how many entries were zeroed.

**Why this priority**: It removes the need for every caller to guess a noise threshold. It also makes results less dependent on the solver used (interior-point solvers without crossover leave more noise than simplex).

**Independent Test**: Hand-built LP, QP and MILP problems whose solutions have known noise entries (constructed by perturbing an exact optimum within tolerance), solved through the toolbox interface. In each:
- the noise entries are exactly 0;
- entries needed for feasibility (each below feasTol, but jointly needed) stay nonzero;
- the returned vector is feasible to feasTol and optimal to optTol;
- turning the rule off returns the unmodified solver vector.

**Acceptance Scenarios**:

1. **Given** an optimal solution with an entry whose zeroing changes no constraint row by more than feasTol and the objective by no more than optTol, **When** it is returned, **Then** that entry is exactly 0 and the reported objective equals the objective of the returned vector.
2. **Given** several small entries in one equality row that are each harmless alone but jointly move the row by more than feasTol, **When** the solution is returned, **Then** enough of them stay nonzero that the row stays within feasTol.
3. **Given** a variable whose bounds exclude zero, or an integer variable, **When** the solution is returned, **Then** it is never zeroed.
4. **Given** a non-optimal status (infeasible, unbounded, error), **When** the solution is returned, **Then** it is unchanged.
5. **Given** the rule is switched off by parameter, **When** the problem is solved, **Then** the solution equals the solver's vector, as before this feature.

---

### User Story 2 - Cycle-free fluxes have exact zeros (Priority: P1)

A modeller calls `cycleFreeFlux` (directly or through the thermo functions). The returned flux vector has exact zeros wherever the cycle-free problem does not need flux, and it still satisfies steady state, bounds and the objective condition to tolerance.

**Why this priority**: Loop residue above feasTol is not solver noise (the regularised solution with that residue is feasible and optimal), so the one rule cannot remove it. Only the cycle-free problem itself can.

**Independent Test**: `cycleFreeFlux` with default parameters on the loop model with input loop flux L ∈ {0, 1e-8, 1e-6, 1e-4, 1e-3, 5e-3, 1e-2, 1, 100}. In each case LOOP1–3 are exactly 0, R1 > 0, and the vector satisfies steady state and bounds to feasTol.

**Acceptance Scenarios**:

1. **Given** the loop model and any L above, **When** `cycleFreeFlux` runs with default parameters, **Then** LOOP1–3 are exactly 0, ‖S v − b‖∞ ≤ feasTol and the bounds hold to feasTol.
2. **Given** a reaction whose bounds exclude zero, **When** `cycleFreeFlux` runs, **Then** it is not zeroed and its bounds hold.
3. **Given** the exact-zero step fails, **When** `cycleFreeFlux` runs, **Then** it returns the regularised result, emits a warning with an identifier, and records the fallback in a diagnostic output. It does not error.

---

### User Story 3 - Nonzero flux is certified per reaction, from a vertex when it matters (Priority: P1)

A modeller, or a toolbox function, has a flux vector and needs to know which reactions *can* carry flux and in which direction. `certifyFluxSigns` classifies each reaction as zero, certified forward, certified reverse, or undecided, with a per-reaction margin. A caller that will make such claims can ask the LP solver for a basic (vertex) solution and can check which kind of solution it received.

**Why this priority**: It is the reliable definition of "nonzero" that replaces the scalar `epsilon` in that role. Without it, the zero class is exact but the nonzero class is still a guess.

**Independent Test**:
- On e_coli_core with gurobi vertices: every nonzero entry is certified; the corrected vector meets the constraints to `certTol`; no entry is undecided.
- On barrier solutions without crossover: every certified entry has a corrected vector meeting `certTol` with the same sign; every undecided entry has |v̂_j| ≤ feasTol.
- On hand-built cases: a reaction needed only through a violated row is undecided; a reaction forced by its bounds (lb > 0 or ub < 0) is certified by the bounds.
- `basicSolution` = 1 with gurobi barrier and crossover off returns `solutionType` 'basic'; with mosek, the basic solution is returned; with pdco, an error with identifier `COBRA:solveCobraLP:basicSolutionUnavailable`.

**Acceptance Scenarios**:

1. **Given** a flux v̂ and the model's constraints, **When** `certifyFluxSigns` runs, **Then** each reaction gets exactly one class, certified classes come with a corrected exactly feasible vector of the same sign, and the per-reaction margin is reported.
2. **Given** an LP solved with `basicSolution` = 1 on a solver able to return a basis, **When** it returns optimal, **Then** `solution.solutionType` is 'basic'.
3. **Given** `basicSolution` = 1 on a solver with no basis, **When** called, **Then** it errors with `COBRA:solveCobraLP:basicSolutionUnavailable`, never silently returning an interior solution.
4. **Given** any LP solve, **When** it returns, **Then** `solution.solutionType` is 'basic', 'interior' or 'unknown'.

---

### User Story 4 - Thermodynamic flux consistency is decided by certified signs (Priority: P1)

A modeller runs `checkModelProperties` or `findThermoConsistentFluxSubset`. Reactions that can only carry flux around a closed loop are reported thermodynamically infeasible for every random seed. A reaction is counted as thermodynamically flux consistent only if its flux in a cycle-free vector is certified nonzero (US3); undecided entries count as not shown consistent, and their number is reported. The imposed minimum flux `epsilon` remains a modelling choice.

**Why this priority**: This is the user-visible defect that PR #2742 targets. It must hold by construction.

**Independent Test**: The loop model with seeds 1–5 gives LOOP1–3 infeasible and R1, EX_A, EX_D feasible. An internal reaction whose bounds cannot reach the imposed minimum (e.g. [0, 5e-6] with epsilon = 1e-5) is excluded from the test without an error, as documented.

**Acceptance Scenarios**:

1. **Given** the loop model, **When** `checkModelProperties` runs with seeds 1–5, **Then** `thermoFluxConsistentRxnBool` is false for LOOP1–3 and true for R1.
2. **Given** e_coli_core, **When** run before and after the feature, **Then** the thermodynamically flux consistent set is unchanged, or every difference is explained in the verification record.
3. **Given** `optCardThermo`, **When** its help text is read, **Then** `epsilon` is described as one modelling threshold: the minimum flux imposed on active reactions and on the production of present metabolites, which also decides which reactions can take part (`lb < -epsilon`, `ub > epsilon`). It is not described as a noise tolerance or a stopping criterion.

---

### User Story 5 - The toolbox-wide change is measured and explained (Priority: P2)

Because noise zeroing is on by default everywhere (and the certification changes the thermo results), the maintainer can see, before merging, every test whose result changes and why.

**Why this priority**: A default change in the solver layer touches every analysis. Principle II requires a documented, approved change with evidence.

**Independent Test**: A full `testAll` run before and after, on the same machine and solvers, with a per-test comparison. Each newly failing test is either fixed by correcting an assertion that relied on noise (with the reason recorded) or reported as a defect.

**Acceptance Scenarios**:

1. **Given** the before/after runs, **When** compared, **Then** no test that passed before fails after, unless the failure is explained as an assertion on noise and the test is corrected under this feature.
2. **Given** the solver-layer timing, **When** measured on a genome-scale LP (Recon3D FBA), **Then** noise zeroing adds at most 5% of the solve time.

### Edge Cases

- **All-zero column, or a variable with no constraint rows**: only its bounds and objective decide.
- **Variables at large magnitude**: never candidates. Only entries whose individual effect on every row is at most feasTol are candidates.
- **Inequality rows**: only the violating direction counts; moving into the interior is allowed.
- **QP objectives**: the objective change includes the quadratic term.
- **Duals (`dual`, `rcost`)**: not modified. Complementary slackness may move by at most the tolerances; this is documented.
- **Solvers that return no primal vector** (mps writer, `stat ≠ 1`): unchanged.
- **`solveCobraLP` called with an explicit `feasTol`/`optTol`**: those values are the tolerances of the rule.
- **Coupled models (C, d)**: coupling rows are constraint rows like any other.
- **k > 1 flux vectors in `cycleFreeFlux`**: each is made exact independently.
- **`relaxBounds = true`**: the exact-zero step uses the relaxed bounds the repair used.
- **`approach = 'lp'`**: already returns exact zeros through the solver layer; the extra step is skipped.
- **PR #2742 merged first**: its scalar threshold is replaced by the exact test; its loop-model test is kept; the default `param.epsilon` returns to feasTol (decided 2026-12-17), since epsilon no longer decides what is nonzero.
- **CLP (conic) problems**: the rule also needs cone membership after zeroing. This is specified in the cross-repository request (FR-012).
- **Certification of loop flux**: loop flux is exactly feasible, so it would be certified. Certification is only meaningful on a cycle-free vector; the thermo callers certify after the exact-zero LP.
- **Certification with inequality (coupling) rows**: rows with slack larger than the change are unaffected; active or violated rows are corrected as equalities.
- **Support columns that are rank deficient**: the least-norm correction is still defined; if the residual cannot be removed within the support, every entry in the rows concerned is undecided.
- **Crossover fails or times out** on a large, badly scaled LP: the solver's status is reported as usual; `cycleFreeFlux` falls back to a non-basic solve and records it, and certification still runs (with a wider undecided band).
- **mosek default**: unchanged unless `basicSolution` = 1; then the basic solution is returned when mosek provides one.
- **QP, MILP, MIQP**: `basicSolution` is LP-only; `solutionType` is 'unknown' for them, except where the interface knows better (documented).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: `solveCobraLP`, `solveCobraQP`, `solveCobraMILP` and `solveCobraMIQP` MUST, for a solution with canonical status 1 (optimal), set to exactly zero a set Z of primal entries such that, with x_Z = 0:
  - (a) every equality row moves by at most feasTol, and no inequality row is violated by more than max(feasTol, its violation before);
  - (b) every zeroed variable's bounds admit 0 (lb ≤ 0 ≤ ub; implementation clarification: a bound that excludes zero, however small, is a modelling statement and is never overridden, consistent with US1 scenario 3);
  - (c) the objective (linear plus quadratic) changes by at most optTol · max(1, |obj|);
  - (d) no integer variable is in Z.

  feasTol and optTol are the values used for that solve.
- **FR-002**: Z MUST be built from the candidates x_j with |x_j| · max_i |A_ij| ≤ feasTol (or |x_j| ≤ feasTol for an all-zero column). If the joint conditions of FR-001 fail, candidates are restored in decreasing order of their largest row effect until they hold. The result is deterministic.
- **FR-003**: After zeroing, `solution.obj` MUST equal the objective of the returned vector, and `solution.slack` (where the interface computes it) MUST be recomputed. `solution.stat` and `origStat` are unchanged. The solution MUST carry a field reporting the number of zeroed entries and the largest row change and objective change caused.
- **FR-004**: The rule MUST be a solver parameter, on by default for LP, QP, MILP, MIQP and CLP (registered in the solver-parameter system), settable per call and globally, with documented default. Off reproduces develop's solution vectors.
- **FR-005**: `cycleFreeFlux` with the default (`'regularised'`) approach MUST return, per flux vector, a vector whose cycle-free entries are exactly zero. It does this by solving one LP with the cycle-free problem's constraints (steady state, bounds as used by the repair, enforced coupling, the objective condition relaxed by feasTol·|c0'v0| in the correct direction), with internal entries the regularised solution does not need fixed to zero and `min ‖v_int‖₁`. Reactions whose bounds exclude zero are never fixed to zero.
- **FR-006**: If the exact-zero LP is not solved, `cycleFreeFlux` MUST return the regularised result for that vector. It MUST emit `warning('COBRA:cycleFreeFlux:exactZeroFallback', ...)` (always, not gated on printLevel; VII-B, Principle IV) and record the fallback in an optional extra output. It MUST NOT error.
- **FR-007**: A `cycleFreeFlux` parameter MUST switch the exact-zero step off, which reproduces develop's output.
- **FR-008**: `findThermoConsistentFluxSubset` (lines 470–476) and `optCardThermo` (line 1524) MUST decide "nonzero flux" by the certified signs of FR-016 on the cycle-free flux: forward if certified +1, reverse if certified −1. Undecided entries MUST count as not shown consistent, and they MUST be reported (`model.thermoUndecidedRxnBool` in the returned model, and the count at printLevel > 0). This replaces `v > 0` / `v < 0`, `abs(v) >= param.epsilon`, and PR #2742's threshold. A parameter `param.certifySigns` (default true) MUST restore develop's tests when false.
- **FR-009**: `optCardThermo`'s help text MUST describe `param.epsilon` as one modelling threshold, no longer used to decide what is nonzero: the minimum flux imposed on active reactions (`bl`, `bu`, `lbz`) and on the production of present metabolites (`lbr`), which also decides which reactions can take part (bound tests at lines 792–794, 968–970, 1110–1112, 1303–1305, unchanged). This corrects the two conflicting descriptions ("stopping criteria", "smallest value considered non-zero"). Internal reactions whose bounds cannot reach epsilon are never tested for thermodynamic consistency. That MUST be recorded as a known limitation (III-Defects) in the header of `testCheckModelProperties.m`, since `optCardThermo` has no verified test of its own, and covered by a test that such a reaction is excluded without an error.
- **FR-010**: Tests MUST assert constraint satisfaction, exact zeros (a discrete property, so exact asserts) and classifications. They MUST NOT compare against stored solution vectors (Principle III).
- **FR-011**: A full `testAll` run (fast mode, the documented local configuration) MUST be made before and after the change, compared per test, and recorded in the verification folder (US4).
- **FR-012**: A request MUST be written to the variationalKinetics repository (owner of `solveCobraCLP`), in the existing `requests/from-cobratoolbox/` format. It asks `solveCobraCLP` to apply the same rule, adding cone-membership to FR-001(a), through the COBRA helper. The COBRA side registers the CLP parameter (FR-004) so the request has a parameter to read.
- **FR-013**: The behaviour changes (FR-001, FR-005, FR-008, FR-009, FR-019, FR-020) are approved under Principle II (Clarifications). They MUST be documented in the help text of each changed function and in the PR description, with the switch that restores the old behaviour where one exists.
- **FR-014**: The fastcc/LP7/LP10/findSparseMode threshold defects MUST be recorded as known defects (III-Defects) in the headers of their existing tests and in the regenerated `test/known-defects.md`, without editing those functions:
  - reactions whose bounds exclude zero but lie below `0.99·epsilon` never enter the consistent set;
  - the noise allowance `0.99·epsilon` is absolute, whatever the coefficient scale;
  - LP10's adaptive scaling can leave the support test at noise level.

  A follow-up note names coordination with the rFASTCORMICS developers.
- **FR-015**: The relationship to PR opencobra#2742 MUST be stated in the PR description: this feature removes the residue at source and makes its threshold unnecessary. If #2742 merges first, rebase onto it and keep its test.
- **FR-016**: A new function `certifyFluxSigns` MUST classify each entry of a flux vector v̂, given the model's constraints (S, b, csense, optional C, d, dsense, lb, ub):
  - **zero** if v̂_j == 0;
  - **certified +1 / −1** if lb_j > 0 / ub_j < 0 (forced by bounds, when v̂ meets those bounds to feasTol), or if the least-norm correction Δ — supported on the nonzero entries of v̂ with room inside their bounds — makes v̂ + Δ meet every constraint to `certTol` and the bounds exactly, with |Δ_j| < |v̂_j|;
  - **undecided** otherwise.

  It MUST return the class per entry, the per-entry margin ε_j = |Δ_j|, and a report (residual before and after, number per class). `certTol` is a parameter, default 1e-9. Sparse throughout; no optimisation solver call.
- **FR-017**: `solveCobraLP` MUST accept a solver-neutral parameter `basicSolution` (default 0, registered for LP). When 1:
  - gurobi: crossover is not disabled (`Crossover` ≠ 0) whatever the method;
  - mosek: basis identification is on and `parseMskResult` returns the basic solution when one exists;
  - cplex interfaces: barrier crossover is not disabled;
  - simplex-only interfaces (glpk, dqqMinos, quadMinos, lp_solve): satisfied as they are;
  - any other interface: error `COBRA:solveCobraLP:basicSolutionUnavailable`.
- **FR-018**: Every `solveCobraLP` solution MUST carry `solution.solutionType` ∈ {'basic', 'interior', 'unknown'}, set from what the solver reports (basis present, solution kind), not from the method requested. `solveCobraQP`, `solveCobraMILP` and `solveCobraMIQP` set it to 'unknown' unless documented otherwise.
- **FR-019**: The exact-zero LP in `cycleFreeFlux` MUST request `basicSolution` = 1. If the interface raises `COBRA:solveCobraLP:basicSolutionUnavailable`, it MUST solve again without the request and record `basic = false` in `exactZeroInfo`; certification still runs.
- **FR-020**: `solveCobraLP`'s gurobi branch MUST report `solution.lpmethod` with Gurobi's numbering for the method actually requested (from `Method` or `lpmethod`): −1 automatic, 0 primal simplex, 1 dual simplex, 2 barrier, 3 concurrent, 4 deterministic concurrent, 5 deterministic concurrent simplex. The current labels (lines 926–940) are shifted by one and miss 0 and 5.

### Key Entities

- **Noise set Z**: the primal entries zeroed by the rule for one solution. Valid only if FR-001 (a)–(d) hold.
- **Noise report**: the solution field with the count, largest row change and objective change.
- **Exact-zero LP**: the extra LP in `cycleFreeFlux`; its diagnostic is per flux vector (polished or fallback, status, residuals).
- **Certified sign**: per entry, one of zero, +1, −1, undecided, with margin ε_j and the corrected witness (FR-016).
- **Solution type**: 'basic', 'interior' or 'unknown', as reported by the solver (FR-018).
- **Modelling threshold**: a constraint the user imposes, e.g. `optCardThermo`'s `epsilon`, LP7's `epsilon`. Not noise; unchanged.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In the solver-layer tests, 100% of constructed noise entries are returned as exact zeros, 0 entries needed for feasibility are zeroed, and every returned vector meets FR-001 (a)–(c). This holds for LP, QP and MILP, with gurobi and with at least one other installed solver.
- **SC-002**: For all 9 input loop sizes, default `cycleFreeFlux` returns LOOP1–3 exactly 0 with ‖S v − b‖∞ ≤ feasTol.
- **SC-003**: `checkModelProperties` reports LOOP1–3 thermodynamically infeasible for 5/5 seeds, with 0 undecided entries on the loop model.
- **SC-004**: The e_coli_core thermodynamically flux consistent set is unchanged, or each difference is explained. Recon3D counts and run time are recorded before and after; the `findThermoConsistentFluxSubset` run time rises by at most 25%.
- **SC-005**: testAll before/after: no unexplained newly failing test; every corrected assertion is listed with its reason; the known-defects count rises only by the FR-014 entries.
- **SC-006**: Noise zeroing costs at most 5% of the LP solve time on Recon3D FBA (median of 5).
- **SC-008**: Certification: on e_coli_core vertex witnesses, 0 undecided entries and every margin ≤ 1e-10; on barrier witnesses without crossover, every certified entry has a corrected vector meeting `certTol` with the same sign, and every undecided entry has |v̂_j| ≤ feasTol. `certifyFluxSigns` on a Recon3D flux vector takes at most 10% of one Recon3D FBA solve.
- **SC-009**: `basicSolution` = 1 yields `solutionType` 'basic' with gurobi (barrier, crossover off requested) and with mosek, and the identified error with pdco. With `basicSolution` = 0 and `zeroNoise` = 0 the returned vectors equal develop's (mosek included).
- **SC-010**: For gurobi `Method` −1 to 5 (and the matching `lpmethod` names), `solution.lpmethod` equals Gurobi's name for that method.
- **SC-007**: With the rule switched off and the `cycleFreeFlux` exact-zero step switched off, the loop-model and e_coli_core solution vectors equal develop's.

## Assumptions

- **Solver policy**: gurobi for LP/QP by default. At least one other installed LP solver (e.g. mosek) is used in the solver-layer tests to show the rule is solver-independent.
- **Out of scope, as follow-ups**:
  - **Duals.** Reduced costs and shadow prices near zero have the same issue.
  - **A dual certificate of thermodynamic consistency.** The cardinality supplement's Problem 17: z_j ≠ 0 ⟺ s_j = 0, so sign(z_j) = N_jᵀy, with forcing bounds handled by relaxing each forcing bound to zero.
  - **fastcc/LP7/LP10** (FR-014).
- **Other noise thresholds remain.** Callers elsewhere in the toolbox that use their own noise thresholds keep them. After this feature those thresholds see cleaner solutions, but are not rewritten here.
- **Sensitive content.** The email exchange with the rFASTCORMICS developers informs FR-014 and the follow-up. Its content and personal details are not copied into repository files.

## Traceability

| Acceptance criterion | Discharging test | src/<domain>/ function under test |
|----------------------|------------------|-----------------------------------|
| US1 / FR-001–FR-004, SC-001 | test/verifiedTests/base/testSolvers/testSolutionNoiseZeros.m (new) | src/base/solvers/solveCobraLP.m, solveCobraQP.m, solveCobraMILP.m, solveCobraMIQP.m, and the shared helper (location in plan) |
| US1 sc.5 / FR-004, SC-007 | testSolutionNoiseZeros.m (switch-off section) | as above |
| US2 / FR-005, SC-002 | test/verifiedTests/analysis/testThermo/testCycleFreeFlux.m (loop section) | src/analysis/thermo/thermoFBA/cycleFreeFlux.m |
| US2 sc.2–3 / FR-006, FR-007 | testCycleFreeFlux.m (forced, fallback, switch-off sections) | src/analysis/thermo/thermoFBA/cycleFreeFlux.m |
| US3 / FR-016, SC-008 | test/verifiedTests/analysis/testFBA/testCertifyFluxSigns.m (new) | src/analysis/FBA/certifyFluxSigns.m (new; location confirmed in plan) |
| US3 / FR-017, FR-018, FR-020, SC-009, SC-010 | test/verifiedTests/base/testSolvers/testBasicSolution.m (new) | src/base/solvers/solveCobraLP.m, src/base/solvers/mosek/parseMskResult.m |
| US2 / FR-019 | testCycleFreeFlux.m (exactZeroInfo.basic) | src/analysis/thermo/thermoFBA/cycleFreeFlux.m |
| US4 / FR-008, SC-003 | test/verifiedTests/reconstruction/testCheckModelProperties/testCheckModelProperties.m (loop section) | src/analysis/thermo/findThermoConsistentFluxSubset/findThermoConsistentFluxSubset.m, src/analysis/thermo/optCardThermo/optCardThermo.m |
| US4 sc.3 / FR-009 | testCheckModelProperties.m (sub-epsilon bounds section; known-limitation header entry) | src/analysis/thermo/optCardThermo/optCardThermo.m |
| US4 sc.2 / SC-004 | — (no source function): verification/ecoli-*.txt, recon3d-*.txt | findThermoConsistentFluxSubset |
| US5 / FR-011, SC-005, SC-006 | — (no source function): verification/testall-before.txt, testall-after.txt, testall-diff.md, solver-overhead.txt | solver layer |
| FR-012 | — (no source function): request file in the variationalKinetics repository | solveCobraCLP (variationalKinetics) |
| FR-013, FR-015 | — (no source function): help text and PR description | changed functions |
| FR-014 | headers of test/verifiedTests/analysis/testFASTCORE/testFASTCC.m, testLP10.m, testFindSparseMode.m; test/known-defects.md | fastcc.m, LP10.m, findSparseMode.m (not edited) |
