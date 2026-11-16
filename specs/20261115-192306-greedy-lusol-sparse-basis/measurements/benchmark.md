# T020: benchmark (FR-007, FR-012; SC-001, SC-002, SC-003)

Command: `matlab -batch "addpath('<measurements>'); benchmark('<worktree>')"`.
- Tree: feature branch `20261115-192306-greedy-lusol-sparse-basis` at commit `27e69354d` plus the implementation.
- MATLAB R2026a, gurobi 13.0.3, seeds 1-5 (`'milp'` seed 1 only), `maxTime = maxNewBasisTime = 7200`.
- Raw rows are in `benchmark.csv` and the log in `benchmark.log`.

Configurations:
- **P**: search alone (`lusolSeed = false, remainingDirections = 'search', sparseBasis = false`).
- **D**: the previous release (the same with `sparseBasis = true`).
- **S**: seed + search.
- **default**: seed + pooled completion.
- **milp**: the opt-in exact mode.

| Instance | Config | Median nnz | Min | Max | Median time (s) |
|---|---|---|---|---|---|
| Recon3T fullRankFR (5,795 × 8,734, d = 236) | P | 32,131 | 31,703 | 35,692 | 24.2 |
| | D | 35,658 | 31,699 | 37,074 | 38.5 |
| | S | 32,138 | 31,700 | 36,079 | 7.8 |
| | **default** | **31,700** | 31,700 | 31,703 | **9.1** |
| | milp (seed 1) | 31,677 | | | 7,289.7, stopped at `maxTime` |
| ecoli_core internal (72 × 74, d = 11) | P | 255 | 244 | 282 | 0.21 |
| | D | 242 | 238 | 245 | 0.70 |
| | S | 250 | 241 | 256 | 0.11 |
| | **default** | **238** | 238 | 238 | 0.24 |
| | milp (seed 1) | 238, certified | | | 1.96 |

Every run returned `complete` with a residual at most 1e-13. In every default and milp run, the seed kept 220 rays
on Recon3T and 6 on ecoli_core.

## Success criteria

- **SC-001**: met. The Recon3T default median time is 9.1 s against a cap of 2 × 24.2 = 48.4 s; it is 2.7× faster
  than P.
- **SC-002**: met. The Recon3T default median weight is 31,700, within the Gate 2 margin of 31,750 and strictly below
  S (32,138). It is also below P (32,131) and D (35,658), with a spread of 3 non-zeros against 4,000–5,400 for the
  others.
- **SC-003**: met. ecoli_core is at the enumerated minimum, 238, on 5 of 5 seeds.

## MILP exchange on Recon3T (research R4)

- **Outcome**: 62 MILPs in 7,290 s, about 2 min each, and one exchange: the 5,376-nnz ray became 5,353, giving
  31,677 in total.
- **Not certified**: `maxTime` (7,200 s) ended the pass before every ray was proved.
- **Interpretation**: the pooled completion is within 23 non-zeros (0.07%) of what the exact mode found in 2 h.
  The exact mode is practical on small models (ecoli_core certified in 2 s) and stays opt-in, as directed.
