# Expected output: denseTailBenchmark

Recorded with MATLAB R2026a, gurobi (MILP: FeasibilityTol 1e-9, IntFeasTol 1e-9, MIPGap 0, TimeLimit 1,800 s), `lrs` from `binary/glnxa64/bin/lrs/lrs`, 2026-12-18. Run as `matlab -batch "cd('<absolute feature folder>'); denseTailBenchmark('ecoli', 1)"` from the repository root (research R7).

## E. coli core (T011)

```text
RESULT benchmark ecoli elements C H O N P S  nRays 54 exactOverRays 238 chosenRays 11 status stat 1 (OPTIMAL) refit 3.74e-16 bigM 701 upper 246 lower 72 lrsTime 0.1 s milpTime 46.2 s
```

The refit residual varies at the level of rounding between runs (1.87e-16 in the first run, 3.74e-16 in the rerun); a rerun is accepted when it is ≤ 1e-9 and every other field matches. MILP time: 62.2 s and 46.2 s.

## iDopaNeuroC (T011)

```text
[Warning: lrs did not finish within 1800 s on dopa: bounds only.]
RESULT benchmark dopa elements  nRays incomplete exactOverRays none chosenRays 0 status not run refit NaN bigM NaN upper n/a lower n/a lrsTime 1800.4 s milpTime NaN s
RESULT benchmark dopa no conserved non-negative element vector: the benchmark has nothing to span
```

Total 1,809.6 s. `lrs` had written 112 rays when the time limit stopped it; the cone's full ray count is unknown. No element vector is conserved on the full network (research R2 exclusions; see analyseDenseRows-expected.md), so there is nothing to span and no bound either: the benchmark does not apply to iDopaNeuroC as specified. Not rerun at T013 (30 minutes).
