# Quickstart: validate certified zero entries

**Prerequisites**:
- R2026a with gurobi (LP/QP/MILP/MIQP) and mosek (EP/CLP), and glpk if it is installed;
- `initCobraToolbox(false)`;
- branch `20261216-143300-certified-zero-flux`;
- `clear functions; rehash` before each run (stale code on the sbgCloud drive).

Write logs to `specs/20261216-143300-certified-zero-flux/verification/` from captured console output; MCP diaries are empty.

1. **Before any src edit**:
   - `verification/loopResidue.m` → `loop-residue-before.txt` (expect 4.7e-7 to 5.1e-6, regularised);
   - e_coli_core and loop-model `checkModelProperties` → `ecoli-before.txt` and `thermo-before.mat` (evidence only);
   - Recon3D counts and `findThermoConsistentFluxSubset` time → `recon3d-before.txt`;
   - Recon3D FBA LP time, median of 5 → `solver-overhead-before.txt`;
   - full testAll in fast mode (research R10) → `testall-before.txt`.
2. **Narrowest tests**, by name, after the edits:
   - `testSolutionNoiseZeros` (solver layer, every available solver);
   - `testCycleFreeFlux`: the loop section has exact zeros for 9/9;
   - `testCheckModelProperties`: loop section, seeds 1–5 (0 undecided); sub-ε bounds section; `certifySigns = false` section;
   - `testBasicSolution` (solution types, `basicSolution`, gurobi labels; SC-009, SC-010);
   - `testCertifyFluxSigns` (vertex and barrier witnesses; SC-008).
3. **Repeat step 1 after the change and compare**:
   - loop residue 0 for all 9 sizes (SC-002);
   - e_coli_core thermo set unchanged or explained (SC-004);
   - Recon3D counts and time ratio of at most 1.25 (SC-004);
   - solver overhead of at most 5% (SC-006);
   - `testall-diff.md` with every transition explained (SC-005).
4. **SC-007**: with `changeCobraSolverParams` setting `zeroNoise` to 0 for LP, QP, MILP and MIQP, and `exactZero = false`, the loop-model and e_coli_core vectors equal the step-1 evidence.
5. **Registry and requests**:
   - regenerate `test/known-defects.md` with `python3 .github/scripts/known_defects.py`; the count rises only by the FR-014 entries;
   - the variationalKinetics request file (REQ-004) is written;
   - `follow-up-fastcc.md` is written.
