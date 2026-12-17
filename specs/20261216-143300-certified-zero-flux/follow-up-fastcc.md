# Follow-up: thresholds in fastcc, LP7, LP10 and findSparseMode

Status: proposed follow-up; recorded as debt by feature `20261216-143300-certified-zero-flux` (FR-014, research R7).
The functions below are **not** edited by that feature. Their defects are recorded in the known-defects registry
(`test/known-defects.md`, from the headers of `testFASTCC.m`, `testLP10.m` and `testFindSparseMode.m`).

This note is written for coordination with the rFASTCORMICS developers, who are working on an improved fastcc and on
scaling. Any change goes through Spec Kit in this repository, with them.

## What this feature changes underneath

Solutions that reach fastcc now come from solver interfaces that apply one noise rule (`zeroSolutionNoise`, default
on): an entry the tolerances of the solve cannot tell apart from zero is returned as exactly 0. Nonzero claims can be
certified per reaction with `certifyFluxSigns` (an exactly feasible flux with the same sign exists). So the fixed
noise allowance in fastcc's support test is no longer the only line between noise and flux.

## The defects

1. **Forced sub-ε reactions are never consistent (wrong result).** A reaction whose bounds exclude zero but lie below
   `0.99·ε` never enters fastcc's consistent set: LP7 rewards only |v_j| ≥ ε, and support is
   `abs(v) >= 0.99*epsilon` (fastcc lines 122, 180). In a feasible model such a reaction is nonzero in every steady
   state, so it is flux consistent by definition.
   Evidence (exploration E9–E14 on the Harvey whole-body model, ε = 1e-5): `Diet_EX_vitd3[d]` with ub −7.0e-6, and
   `Diet_EX_adpcbl[d]` with bounds [−4.3e-6, −2.9e-6], are reported inconsistent.
2. **The noise allowance is absolute (limitation).** The factor 0.99 allows 0.01·ε = 1e-6 of noise whatever the
   coefficients of the column, so the allowance is too loose for large coefficients and too tight for small ones.
3. **Adaptive scaling in LP10 can put the support threshold at noise level (wrong result).** Fixed scaling
   multiplies b, lb, ub and ε by 1e4, far above solver noise. Adaptive scaling sets the threshold to 10·min(v(K)),
   from the LP7 output, without scaling; when min(v(K)) is near noise, the support test in findSparseMode
   (`abs(v) >= 0.99*epsilon`, line 71) admits noise. Each sparse mode is reported optimal, yet their union can be an
   inconsistent model: the rFASTCORMICS developers measured consistent outputs for 9 of 20 models with adaptive
   scaling and 20 of 20 with the fixed factor, and their test failed on the ill-scaled `ME_matrix_GlcAer_WT`.
4. **findSparseMode support test (limitation).** The same absolute `abs(v) >= 0.99*epsilon` at line 71.

Related fixes already in develop: 3bec32e20 (fastcc's irreversible set taken after the flip) and 47766ffdc (LP7
`allowNegative`). With them fastcc runs on Harvey without an infeasible LP, but did not finish in 2 h (2,344
reversible reactions left).

## Proposed changes

- Decide support on certified signs, or at least on exact zeros from the solver layer, so the 0.99 allowance can
  become exact (support = `v ~= 0` after the noise rule, or `certifyFluxSigns` classes ±1).
- Add every reaction whose bounds exclude zero to the consistent set once one LP shows that the model is feasible.
- Decide support on the unscaled solution, whatever the scaling used to solve.
- Check every fastcore output with fastcc (the union of sparse modes must be consistent).

## Tests

- `ME_matrix_GlcAer_WT` (ill-scaled), with fixed and adaptive scaling.
- The 20-model set of the rFASTCORMICS developers: consistent outputs for 20 of 20 with either scaling.
- A hand-built model with a forced sub-ε exchange (bounds [−4.3e-6, −2.9e-6]) that must be reported consistent.
- Assertions check feasibility and consistency of the outputs (constitution III), not stored vectors.
