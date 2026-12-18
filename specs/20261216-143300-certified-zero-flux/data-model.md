# Data model: Certified zero entries

Problem (interface form): minimise or maximise c'x (+ ½x'Fx), subject to A x {=,≤,≥} b (row sense `csense`), lb ≤ x ≤ ub, and `vartype` ∈ {C, I, B}. Here x ∈ ℝⁿ, A ∈ ℝ^{m×n}.

| Entity | Shape | Meaning | Rules |
|---|---|---|---|
| a | n × 1 | column scale, a_j = max_i \|A_ij\| | a_j = 1 for an all-zero column |
| C (candidates) | index set | entries that may be noise | x_j ≠ 0, vartype 'C', lb_j ≤ 0 ≤ ub_j, \|x_j\|·a_j ≤ feasTol |
| Z (noise set) | index set ⊆ C | entries set to 0 | joint check (research R2, step 2) holds |
| Δ | m × 1 | row change, −A(:,Z) x_Z | 'E' rows: \|Δ_i\| ≤ feasTol; 'L'/'G' rows: violation after ≤ max(feasTol, violation before) |
| solution.zeroNoise | struct | noise report | `applied`, `nZeroed`, `nRestored`, `maxEqualityChange`, `maxInequalityIncrease`, `objectiveChange` |
| exactZeroInfo(i) | struct, 1 × k | `cycleFreeFlux` exact-zero LP, per vector | `applied`, `stat`, `origStat`, `nFixedZero`, `residualSteadyState`, `maxBoundViolation` |

States, per solution:
- stat ≠ 1, or `zeroNoise` = 0 → unchanged, with `applied` = false;
- stat = 1 → candidates → joint check → restoration as needed → zeroed, with `applied` = true. `nZeroed` may be 0.

States, per `cycleFreeFlux` vector: QP → exact-zero LP → {exact | fallback (QP result, warning, `applied` = false)}; or `exactZero` = false → QP result.

Modelling thresholds (unchanged, not noise): `optCardThermo` `param.epsilon` in `bl`, `bu`, `lbz`, `lbr`; LP7/LP10 `epsilon`.

Amendment 2:

| Entity | Shape | Meaning | Rules |
|---|---|---|---|
| signClass | int8 n × 1 | certified sign | 0 zero, +1, −1, 2 undecided (contracts/certifyFluxSigns.md) |
| margin ε_j | n × 1 | per-reaction certification margin | \|Δ_j\| for certified free entries, 0 for zero or bound-forced, Inf for undecided |
| Δ (correction) | n × 1, supported on F | least-norm correction to an exactly feasible vector | F = nonzero entries with room inside both bounds |
| solution.solutionType | char | kind of LP solution returned | 'basic', 'interior', 'unknown' |
| exactZeroInfo(i).basic | logical | the exact-zero LP returned a basic solution | false after the unavailable-basis fallback |

States, per thermo nonzero decision: cycle-free vector → `certifyFluxSigns` → {forward, reverse, zero, undecided (counted, not consistent)}; or `certifySigns` = false → develop's `v > 0` / `v < 0`.
