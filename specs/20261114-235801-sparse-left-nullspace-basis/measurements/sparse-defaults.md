# T010: pool size and exchange threshold

Script: `research/chooseSparseDefaults.m`; raw logs `results/20261114-sparse-left-nullspace-basis/research/choose-*.log`.
R2026a, gurobi 13.0.3, 2026-11-15. The raw-Harvey run (T003) was running on the same machine, so wall times are
indicative; LP counts and weights are exact.

## ecoli_core internal (fixture, exact minimum 238), exchange on, threshold median + 1

| Variant | seed 1 | seed 2 | seed 3 |
|---|---|---|---|
| aim off | 250 | 255 | 244 |
| pool 1 | 242 | 241 | 242 |
| pool 10 | 247 | 241 | 241 |
| pool 20 | **238** | **238** | **238** |
| pool 20, stale pooled candidates dropped | 241 | 238 | 241 |
| pool 1, threshold 100 (no exchange here) | 259 | 244 | 250 |

## Recon3D internal (nullity 251), exchange on, threshold median + 1, all runs complete

| Variant | Weights, seeds 1-5 | Median weight | Median time |
|---|---|---|---|
| aim off | 42,233 / 38,180 / 45,726 / 38,220 / 41,781 | 41,781 | 22.6 s |
| pool 1 | 34,566 / 34,582 / 34,555 / 34,569 / 39,942 | 34,569 | 66.0 s (2.9x) |
| pool 10 | 40,940 / 51,090 / 45,720 / 50,713 / 56,496 | 50,713 | 71.3 s |
| pool 20 | 40,316 / 53,253 / 40,332 / 54,646 / 45,720 | 45,720 | 75.0 s |
| pool 25 (d/10) | 44,905 / 46,495 / 40,331 / 52,100 / 45,720 | 45,720 | 76.0 s |
| pool 1, threshold 100 | same as pool 1 | 34,569 | 36.4 s (1.6x) |
| pool 1, threshold 500 | same as pool 1 | 34,569 | 35.6 s |

- The weight cut comes from the dozen largest rays: thresholds 100 and 500 give the same weights as median + 1,
  with 120 and 110 exchange LPs instead of 640.
- Pools above 1 make Recon3D heavier, often heavier than the aim off: larger candidates left in the pool are
  accepted once their anchors are covered. Dropping such stale candidates loses ecoli exactness.

## Decision (maintainer, 2026-11-15: "Pool 1, relax SC-002")

No variant met the T010 rule (exact on ecoli 3/3 and the lowest Recon3D median within 2x), so the options went to
the maintainer, who chose:
- **pool size 1**;
- **exchange**: rays above median support + 1, the largest `max(10, ceil(nullity/20))` of them (Recon3D 13,
  Harvey 111), `sparseExchangeAttempts` = 10;
- **SC-002 revised**: on the fixture, lighter than the aim off and within 2% of the minimum (ecoli: 241-242).
