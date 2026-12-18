# Quickstart: validate certified zero flux

Prerequisites: R2026a (local) with gurobi; COBRA initialised (`initCobraToolbox(false)`); branch `20261216-143300-certified-zero-flux`. Write logs to `specs/20261216-143300-certified-zero-flux/verification/` from captured console output (MCP diaries are empty; see memory).

1. Baseline before any edit (on this branch, still equal to develop):
   - the loop-residue table (`verification/loopResidue.m`, a copy of the investigation script): expect regularised residue 4.7e-7 to 5.1e-6.
   - e_coli_core: `checkModelProperties` thermo sets, saved as `verification/ecoli-before.mat` (verification evidence only, not a test fixture).
   - Recon3D: `findThermoConsistentFluxSubset` via `checkModelProperties`, giving counts (thermo consistent, forward, reverse) and time, in `verification/recon3d-before.txt`.
2. Narrowest tests after the change (by name, with gurobi):
   - `testClassifyFluxSign` (no solver).
   - `testCycleFreeFlux`: the loop section gives 9/9 exact zeros, ‖Sv − b‖∞ ≤ τ.
   - `testCheckModelProperties`: loop section seeds 1–5, LOOP1–3 false, R1 true; also with `nonZeroRule = 'scalar'`, epsilon = 0.
3. Re-run step 1. Expect: loop residue 0 for all 9 sizes; e_coli_core thermo set identical (SC-003); Recon3D counts and time ratio recorded (SC-004, ≤ 1.25).
4. SC-006: `exactZero = false` and `nonZeroRule = 'scalar'`, epsilon = 0: loop model and e_coli_core outputs equal the step-1 baseline.
5. `test/known-defects.md`: regenerate; count must not increase. checkcode: no new messages on the edited files.
