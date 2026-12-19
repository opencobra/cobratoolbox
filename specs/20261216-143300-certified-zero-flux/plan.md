# Implementation Plan: Certified zero entries in optimisation solutions

**Branch**: `20261216-143300-certified-zero-flux` | **Date**: 2026-12-16 (re-planned after the re-scope; amendment 2 the same day) | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/20261216-143300-certified-zero-flux/spec.md`. The plan from before the re-scope is in `superseded/`.

## Summary

Three changes and two records:

1. **One noise rule in the solver layer.** A new helper, `zeroSolutionNoise`, is called by `solveCobraLP`, `solveCobraQP`, `solveCobraMILP` and `solveCobraMIQP` on every optimal solution. It sets to exactly zero the continuous entries the solve's own feasTol and optTol cannot tell apart from zero (research R1–R4). It is on by default through a new solver parameter, `zeroNoise`.
2. **Exact zeros in `cycleFreeFlux`.** One extra LP after the regularised QP removes loop residue, which is not solver noise (R5).
3. **Certified signs and basic solutions (amendment 2).** A new function, `certifyFluxSigns`, classifies each flux entry as zero, certified forward, certified reverse or undecided, with a per-reaction margin (R14). A new LP parameter, `basicSolution`, asks for a vertex, and every LP solution reports `solutionType` (R15). The gurobi method labels are corrected (R16).
4. **Thermo callers.** They decide nonzero by certified signs on the cycle-free vector; undecided entries are counted and not taken as consistent. `optCardThermo`'s `epsilon` keeps only its modelling role (R6).
5. **Records.** The fastcc/LP7/LP10/findSparseMode threshold defects go in the known-defects registry, with a follow-up note for coordination with the rFASTCORMICS developers (R7). A request asks variationalKinetics to apply the rule in `solveCobraCLP` (R11).
6. **Evidence.** A full testAll before and after, with every transition explained (R10).

## Technical Context

**Language/Version**: MATLAB. R2026a locally, R2024b on CI.

**Primary Dependencies**: the COBRA solver interfaces (`solveCobraLP/QP/MILP/MIQP`, `parseSolverParameters`, `getCobraSolverParams`). gurobi by default; mosek and glpk are also exercised.

**Storage**: N/A. Evidence goes in `specs/<feature>/verification/`.

**Testing**: `test/verifiedTests` scripts using `prepareTest`. Run by name: `testSolutionNoiseZeros`, `testBasicSolution`, `testCertifyFluxSigns`, `testCycleFreeFlux`, `testCheckModelProperties`. Then the full testAll in fast mode, before and after.

**Target Platform**: Linux, locally and on CI Docker.

**Project Type**: Library (scientific toolbox).

**Performance Goals**:
- noise zeroing costs at most 5% of the Recon3D FBA solve time (SC-006);
- `findThermoConsistentFluxSubset` on Recon3D is at most 25% slower (SC-004);
- `certifyFluxSigns` on a Recon3D vector costs at most 10% of one Recon3D FBA solve (SC-008).

**Constraints**:
- returned vectors meet the solve's feasTol and optTol (absolute residuals);
- entries not zeroed are bit-identical;
- `stat`, `origStat` and the duals are unchanged;
- switches reproduce develop.

**Scale/Scope**:
- src edits: 4 interfaces, 2 parameter files, `parseMskResult`, `cycleFreeFlux`, `optCardThermo`, `findThermoConsistentFluxSubset`; plus 2 new src functions (`zeroSolutionNoise`, `certifyFluxSigns`);
- tests: 3 new tests, 2 extended tests, 3 test headers (known defects);
- 1 cross-repository request; 1 follow-up note.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- **Scientific code quality (I)**:
  - Amendment 2 separates three concepts: noise (zero), certified nonzero (an exact witness exists), and modelling minimum (`epsilon`). "Thermodynamically flux consistent" now requires a certified sign; undecided is reported, never silently counted.
  - `solution.lpmethod` for gurobi currently mislabels the method (R16); the fix restores the meaning of that field.
  - The rule never changes what a solution means. The zeroed vector satisfies the same tolerances the solver promised, and `stat` and `origStat` keep their meaning.
  - `solution.obj` is kept consistent with `full`, so the definition of the result (I) is preserved.
  - Modelling thresholds (`optCardThermo` `epsilon`, LP7/LP10 `epsilon`) are kept apart from noise and left unchanged.
- **Backward compatibility (II)**:
  - The default changes — `zeroNoise` = 1, `exactZero` = true, exact tests in the thermo callers — are approved in the spec (Clarifications, FR-013).
  - Switches restore develop: `zeroNoise` = 0, `exactZero` = false, `certifySigns` = false. `basicSolution` defaults to 0, so solver behaviour (including mosek's interior-point preference) is unchanged unless requested. The gurobi label fix changes a text field that was wrong; it is documented in the PR.
  - New outputs and fields are optional or additive.
  - The solver-interface contract (`.stat`, `.origStat`, `.full`, `.obj`) keeps its semantics; this is documented in each help text.
- **Testing and reproducibility (III)**:
  - Tests, narrowest first: `testSolutionNoiseZeros`, then `testCycleFreeFlux`, then `testCheckModelProperties`. They use exact asserts for zeros and classifications, tolerances for residuals, fixed seeds, and no stored vectors.
  - The full testAll comparison is evidence for SC-005.
  - III-Defects entries are added for the fastcc family.
- **User experience and diagnostics**:
  - `solution.zeroNoise` reports what was done.
  - The `cycleFreeFlux` fallback warning is always emitted, with an identifier (VII-B; IV, which forbids removing material diagnostics).
  - Nothing new is printed at printLevel 0.
- **Performance and numerical integrity (IV)**:
  - The helper is O(nnz(A)) plus restoration, with no solver call. The cost is measured (SC-006).
  - Solution quality cannot get worse: each row moves by at most feasTol and the objective by at most optTol.
  - No verification step is removed. The existing primal/dual checks in `solveCobraQP` run after zeroing.
- **External-solver configuration audit**: research R12.
  - The helper uses no solver.
  - The exact-zero LP uses gurobi with its defaults (Method −1, crossover on, tolerances 1e-6, presolve on). No mismatch with the problem's profile, which is a sparse continuous LP.
  - Representative instances: the loop model, e_coli_core, Recon3DModel_301.
- **Dependency minimisation (XI)**: none new.
  - `testSolutionNoiseZeros` uses `prepareTest('needsLP', true)`, and its QP and MILP sections skip when no QP or MILP solver is available.
  - The helper is base MATLAB.
- **Spec-driven scope control (V, VI)**:
  - **Edit**:
    - `src/base/solvers/solveCobraLP.m`, `solveCobraQP.m`, `solveCobraMILP.m`, `solveCobraMIQP.m`;
    - `src/base/solvers/param/getCobraSolverParams.m`, `getCobraSolverParamsOptionsForType.m` (`zeroNoise`, `basicSolution`);
    - `src/base/solvers/mosek/parseMskResult.m` (option to prefer the basic solution; default unchanged);
    - `src/analysis/thermo/thermoFBA/cycleFreeFlux.m`;
    - `src/analysis/thermo/optCardThermo/optCardThermo.m`;
    - `src/analysis/thermo/findThermoConsistentFluxSubset/findThermoConsistentFluxSubset.m` (certified signs at lines 470–476, `certifySigns`, help text);
    - `test/verifiedTests/analysis/testThermo/testCycleFreeFlux.m`;
    - `test/verifiedTests/reconstruction/testCheckModelProperties/testCheckModelProperties.m`;
    - the headers of `test/verifiedTests/analysis/testFASTCORE/testFASTCC.m`, `testLP10.m` and `testFindSparseMode.m`;
    - `test/known-defects.md` (regenerated);
    - test assertions found by the testAll comparison to rely on noise. Each one is listed with its reason; any other test file is out of scope unless recorded as a deviation.
  - **Add**:
    - `src/base/solvers/zeroSolutionNoise.m`;
    - `test/verifiedTests/base/testSolvers/testSolutionNoiseZeros.m`;
    - `src/analysis/FBA/certifyFluxSigns.m` and `test/verifiedTests/analysis/testFBA/testCertifyFluxSigns.m`;
    - `test/verifiedTests/base/testSolvers/testBasicSolution.m`.
  - **Outside this repository**: `~/drive/sbgCloud/projects/variationalKinetics/repo/requests/from-cobratoolbox/REQ-004-solveCobraCLP-zero-noise.md`. It is written, but not committed there without the maintainer's word.
  - **Read-only**:
    - fastcc, LP7, LP10, findSparseMode (FR-014);
    - `checkModelProperties`, `checkThermoFeasibility`;
    - the existing QP/LP rows in `cycleFreeFlux`, with its known defects 1–3;
    - the solver branches inside the interfaces, except: the post-solve block (all four); in `solveCobraLP`, the crossover/basis settings when `basicSolution` = 1, the `solutionType` assignment, and the gurobi `lpmethod` label mapping (lines 918–940).
- **MATLAB coding standards (VII)**:
  - no evalc; warnings visible; `ME.stack` in catch blocks; `exist`/`isfield` instead of nargin;
  - `checkcode` before and after;
  - the matlab-review-code skill is used for review.
- **Parameter-setting fidelity**: N/A.
- **Alternative-runtime debt (VIII-Runtime)**:
  - The helper is plain MATLAB.
  - The request REQ-004 concerns CLP in variationalKinetics. It is not runtime debt, and no RUNTIME-DEBT marker is involved.
- **Artifact placement (IX)**:
  - the helper goes in `src/base/solvers/`, beside the interfaces;
  - the test goes in `test/verifiedTests/base/testSolvers/`;
  - evidence goes in `specs/<feature>/verification/` (large `.mat` evidence is not committed);
  - the follow-up note goes in `specs/<feature>/`.
- **Privacy**: correspondence with external developers is summarised in research R7 without quotation, names or contact details.

Gate result: **PASS**. The Principle II behaviour changes are approved in the spec.

## Project Structure

### Documentation (this feature)

```text
specs/20261216-143300-certified-zero-flux/
├── spec.md, plan.md, research.md (R1–R16), data-model.md, quickstart.md
├── contracts/zeroSolutionNoise.md   # helper + interface, cycleFreeFlux, thermo contract changes
├── contracts/certifyFluxSigns.md    # certificate + solveCobraLP basicSolution/solutionType
├── checklists/requirements.md
├── human-loop.md
├── follow-up-fastcc.md               # written during implementation (FR-014)
├── superseded/                       # pre-re-scope artifacts
├── verification/                     # evidence, testAll before/after, loopResidue.m
└── tasks.md
```

### Source Code (repository root)

```text
src/base/solvers/
├── zeroSolutionNoise.m            # new: the one rule
├── mosek/parseMskResult.m         # option: prefer the basic solution
├── solveCobraLP.m, solveCobraQP.m, solveCobraMILP.m, solveCobraMIQP.m   # call it post-solve
└── param/getCobraSolverParams.m, param/getCobraSolverParamsOptionsForType.m  # zeroNoise
src/analysis/thermo/
├── thermoFBA/cycleFreeFlux.m      # exact-zero LP, exactZero param, exactZeroInfo output
├── optCardThermo/optCardThermo.m  # certified signs at 1524; epsilon = modelling minimum only
└── findThermoConsistentFluxSubset/findThermoConsistentFluxSubset.m   # certified signs, certifySigns param
src/analysis/FBA/certifyFluxSigns.m  # new: per-reaction certificate
test/verifiedTests/
├── base/testSolvers/testSolutionNoiseZeros.m   # new
├── base/testSolvers/testBasicSolution.m        # new: solutionType, basicSolution, gurobi labels
├── analysis/testFBA/testCertifyFluxSigns.m     # new
├── analysis/testThermo/testCycleFreeFlux.m     # sections + exemption lines
├── reconstruction/testCheckModelProperties/testCheckModelProperties.m   # loop + sub-ε sections
└── analysis/testFASTCORE/testFASTCC.m, testLP10.m, testFindSparseMode.m   # known-defect headers
```

**Structure Decision**: the existing toolbox layout. The helper sits with the solver interfaces that call it.

## Phases

1. **Baselines** (no src edits): loop residue, e_coli_core and loop thermo evidence, Recon3D thermo counts and time, Recon3D FBA LP time, full testAll before, checkcode before.
2. **Foundation (US1)**: `testSolutionNoiseZeros` first (direct helper sections), then `zeroSolutionNoise`, then the parameter registration, then the four interfaces, then the end-to-end sections.
3. **US3, solver part**: `testBasicSolution` first, then `basicSolution` registration, the gurobi/mosek/cplex settings, `solutionType`, the gurobi labels, `parseMskResult`.
4. **US2**: `cycleFreeFlux` exact-zero LP (requesting a basic solution) and its test sections (fallback probe first).
5. **US3, certificate**: `testCertifyFluxSigns` first, then `certifyFluxSigns`.
6. **US4**: certified signs in `findThermoConsistentFluxSubset` and `optCardThermo`, the `certifySigns` switch, help text, and the `testCheckModelProperties` sections.
7. **US5 and records**:
   - full testAll after, the comparison, and corrections of assertions on noise;
   - overhead and Recon3D evidence;
   - known-defect headers and registry;
   - the follow-up note;
   - the REQ-004 request;
   - the PR text (FR-013, FR-015);
   - checkcode after;
   - the receipt.

## Complexity Tracking

No violations. One cross-repository file is written (REQ-004). The FR-012 request convention requires it, and it is not committed without the maintainer.
