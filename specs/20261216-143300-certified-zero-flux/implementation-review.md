# Implementation Review

## Summary

**Amendment 2 (2026-12-16, after the first Gate 2):** zero, certified nonzero and undecided are separated. A new `certifyFluxSigns` gives a per-reaction certificate and margin (measured on e_coli_core: margins of at most 7e-14 at vertices, and an undecided band of at most 4e-9 on barrier output). A new LP parameter, `basicSolution`, requests a vertex, and every LP solution reports `solutionType`. The thermo callers decide nonzero by certified signs; undecided reactions are reported, not counted as consistent. The gurobi `lpmethod` labels are fixed. Finding: mosek LP results in COBRA are interior-point solutions by default, because `parseMskResult` prefers them; that default is kept. 41 tasks (was 32).

**One noise rule in the solver layer.** Every optimal LP, QP, MILP and MIQP solution gets a new helper, `zeroSolutionNoise`. It sets to exactly 0 the continuous entries that the solve's own feasTol and optTol cannot tell apart from zero. It is on by default (`zeroNoise = 1`), and callers can use exact `x ~= 0` tests.

**Other changes and records:**
- **`cycleFreeFlux`**: gets an exact-zero LP after its regularised QP. Loop residue (0.5–5 × feasTol, measured) is not solver noise, so the solver-layer rule cannot remove it.
- **`optCardThermo`**: its nonzero count becomes exact. Its `epsilon` is documented as one modelling threshold.
- **fastcc/LP7/LP10/findSparseMode**: their threshold defects are recorded as known-defect debt, with a follow-up note for coordination with the rFASTCORMICS developers.
- **`solveCobraCLP`**: it lives in variationalKinetics, so it gets a request (REQ-004).
- **testAll**: a full run before and after, with every transition explained.

## Embedded Core Commands Completed

- **constitution**: checked (v1.11.0).
- **specify**: run, then rewritten after the maintainer's re-scope.
- **clarify**: 1 question (defaults on, documented), plus re-scope decisions Q1 (on everywhere, including CLP) and Q2 (fastcc as coordinated follow-up, marked as debt).
- **checklist**: requirements.md, 16/16.
- **plan**: re-run after the re-scope (research R1–R13).
- **tasks**: 32 tasks.
- **analyze**: run twice.
  - First run: I1 and I2 (HIGH), which led to the re-scope.
  - Second run: H1 (HIGH), M1, L1, L2, all remediated.

## Cross-Artifact Analysis Summary

- **H1, remediated.** `optCardThermo`'s bound tests `lb < -epsilon` / `ub > epsilon` are a modelling test, not a noise test. Making them exact would make `bl > ub` infeasible for sub-epsilon reactions. They stay. The limitation (such reactions are never tested) is recorded and tested. The Harvey sub-epsilon reactions are forced exchanges, which are handled separately.
- **M1, L1, L2, remediated**: the test epsilon is set explicitly; the purpose of the support heuristic is stated; the `cplex_direct` path is named.
- **Coverage**: 100% (15 FR, 7 SC). No constitution violations.

## Proposed Implementation Scope

- **Tasks proposed**: T001–T041 (all).
- **First independently testable slice**: Phase 1 (baselines, T001–T006) plus Phase 2 (US1, the solver-layer rule, T007–T014). After it, every caller sees certified solutions, and `testSolutionNoiseZeros` proves the rule for every available solver.
- **Files likely to change (src)**:
  - `src/base/solvers/{solveCobraLP,solveCobraQP,solveCobraMILP,solveCobraMIQP}.m`;
  - `src/base/solvers/param/{getCobraSolverParams,getCobraSolverParamsOptionsForType}.m`;
  - new `src/base/solvers/zeroSolutionNoise.m`;
  - `src/analysis/thermo/thermoFBA/cycleFreeFlux.m`;
  - `src/analysis/thermo/optCardThermo/optCardThermo.m` (line 1524 and help text);
  - `findThermoConsistentFluxSubset.m` (certified signs at lines 470–476, `certifySigns`, `thermoUndecidedRxnBool`);
  - `src/base/solvers/mosek/parseMskResult.m` (prefer-basic option);
  - new `src/analysis/FBA/certifyFluxSigns.m`.
- **Files likely to change (tests and registry)**:
  - new `test/verifiedTests/base/testSolvers/testSolutionNoiseZeros.m`, `testBasicSolution.m`, and `test/verifiedTests/analysis/testFBA/testCertifyFluxSigns.m`;
  - `testCycleFreeFlux.m`, `testCheckModelProperties.m`;
  - the headers of `testFASTCC.m`, `testLP10.m` and `testFindSparseMode.m`;
  - `test/known-defects.md`;
  - test assertions that the testAll comparison shows to rely on noise, each listed with its reason.
- **Outside this repository**: `variationalKinetics/repo/requests/from-cobratoolbox/REQ-004-solveCobraCLP-zero-noise.md` is written but not committed.
- **Files that should NOT change**:
  - fastcc.m, LP7.m, LP10.m, findSparseMode.m;
  - checkModelProperties.m, checkThermoFeasibility.m;
  - the solver branches inside the interfaces;
  - the existing QP/LP rows of `cycleFreeFlux`.

## Tests and Validation Expected

1. `testSolutionNoiseZeros`, the narrowest, run with every available solver (gurobi, mosek, glpk).
1a. `testBasicSolution` (solution types, `basicSolution`, gurobi labels) and `testCertifyFluxSigns` (vertex and barrier witnesses, hand-built cases).
2. `testCycleFreeFlux`: loop section with exact zeros for 9/9 input loop sizes; forced, fallback (if it can be built), switch-off, k = 2, `relaxBounds` and `'lp'` sections.
3. `testCheckModelProperties`: loop model infeasible for 5/5 seeds; sub-epsilon limitation documented.
4. Full testAll in fast mode, before and after, compared (~30 min each).
5. Evidence:
   - loop residue before/after;
   - e_coli_core thermo set;
   - Recon3D thermo counts and time (≤ 1.25×);
   - solver overhead (≤ 5%);
   - SC-007 switch-off equality;
   - known-defects count;
   - checkcode.

## Blocking Issues

None.

## Acceptable Risks

- **The certificate is linear algebra on the support**, not a proof by a solver. A badly conditioned support can leave entries undecided; they are reported, never counted as consistent.
- **Recon3D undecided counts are unknown until T031/T033.** If many genome-scale reactions end up undecided, that is reported at Gate 3 with options (e.g. requesting a basic solution in more callers), not tuned silently.

- **Every LP/QP/MILP/MIQP result changes.** This is an approved default. Some existing tests may assert on noise values; T023 finds, corrects and lists them. If a real regression appears, it stops at Gate 3.
- **The `cycleFreeFlux` fallback may not be constructible** in a test (R9). If so, FR-006 is checked by code reading, and the receipt lists it as unverified.
- **CLP is not covered in this repository** until variationalKinetics acts on REQ-004.
- **Rebase on PR #2742.** If it merges first, rebase: its threshold is reverted to the exact test and its test is kept.

## Analyze (after amendment 2)

- **M2 (MEDIUM), remediated**: where the undecided set is reported was vague. It is now `model.thermoUndecidedRxnBool` in the returned model (spec FR-008, research R6, contract, T029, T030).
- **M3 (MEDIUM), remediated**: testBasicSolution (c) could not reach mosek's raw result to rebuild develop's vector. It now asserts `solutionType` 'interior' by default, and develop-equality moved to T034 against the T002 baseline.
- **L3 (LOW), remediated**: the corrected witness is now a contract output, `report.correctedFlux`, so the T026(b) test is definite.
- **Coverage**: FR-001–FR-020 and SC-001–SC-010 each have at least one task. No constitution violations. 0 critical.

## Human Approval
- Approved: yes (the first approval, of T001–T032, was superseded by amendment 2)
- Approved option: Approve all 41 tasks (Recommended)
- Approved tasks/scope: T001–T041
- Required implementation invocation per constitution: `/speckit-implement`, or the agent-assign pipeline (assign → validate → execute)
- Date (UTC): 2026-12-16
