# Contract: certifyFluxSigns

```matlab
[signClass, margin, report] = certifyFluxSigns(model, v, param)
```

**Inputs**
- `model`: struct with `S` (m × n), `lb`, `ub`. Optional: `b` (default 0), `csense` (default all 'E'), `C`, `d`, `dsense` (coupling rows).
- `v`: n × 1 finite flux vector (typically after the noise rule and the `cycleFreeFlux` exact-zero LP).
- `param` (optional): `certTol` (default 1e-9), `feasTol` (default from `getCobraSolverParams('LP','feasTol')`), `printLevel` (default 0).

**Outputs**
- `signClass`: int8 n × 1 — 0 zero, +1 certified forward, −1 certified reverse, 2 undecided (constant documented in the help).
- `margin`: n × 1, ε_j = |Δ_j| for certified entries in the free set, 0 for zero entries and entries certified by bounds, `Inf` for undecided entries.
- `report`: struct with `residualBefore`, `residualAfter`, `nZero`, `nForward`, `nReverse`, `nUndecided`, `nForcedByBounds`, `method` ('normal': regularised normal equations A(:,F)A(:,F)' + μI with μ = 1e-12·max diagonal, refined until converged or stalled; 'lsqminnorm': the fallback when that residual exceeds certTol; 'none': no correction needed), `correctedFlux` (v + Δ, the witness of guarantee 2) and `witnessFeasible`.

**Guarantees**
1. Each entry has exactly one class. `v_j == 0` ⇔ class 0.
2. For every certified ±1 entry outside the bound-forced set, the vector v + Δ satisfies the constraint rows to `certTol`, the bounds to `certTol`, sign((v + Δ)_j) = sign(v_j), and |(v + Δ)_j|·max_i|A_ij| > `certTol` (an entry the witness leaves at the scale of the tolerance may be zero in the exact solution and is not certified).
2a. (2026-12-17, found on Recon3D) If the correction cannot satisfy some rows, the entries of those rows whose bounds allow zero are set to zero in the witness (they become undecided) and the rest is corrected again; a failure is local to those rows, not to the whole vector.
3. An entry with lb_j > 0 (ub_j < 0) is certified +1 (−1) if v meets that bound to feasTol.
4. Deterministic; no optimisation solver call; sparse.

**Errors**: `COBRA:certifyFluxSigns:dimension`, `COBRA:certifyFluxSigns:nonFinite`.

# Contract change: findThermoConsistentFluxSubset (amendment 2)

- New `param.certifySigns` (default true). The returned `model` gains `thermoUndecidedRxnBool` (internal reactions whose cycle-free flux was nonzero but not certified).

# Contract change: solveCobraLP (amendment 2)

- **New solver parameter** `basicSolution` (default 0, LP only). When 1, the interface returns a basic solution or errors with `COBRA:solveCobraLP:basicSolutionUnavailable` (research R15).
- **New field** `solution.solutionType` ∈ {'basic', 'interior', 'unknown'} on every solution (also QP/MILP/MIQP, as 'unknown' unless documented).
- **gurobi `solution.lpmethod`**: Gurobi's numbering, from the effective `Method` (research R16).
- **mosek**: `parseMskResult` gains an option to prefer the basic solution; its default preference is unchanged.
