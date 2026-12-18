# Data Model: Why the conservation basis has a few dense rows

| Entity | Fields | Rules |
|---|---|---|
| Internal network | `N` (m × n sparse), `mets`, `rxns`, `metFormulas`, `metCharges` (if present), `SConsistentMetBool`, `SConsistentRxnBool`, consistency certificate residual | selected by Booleans only (FR-001, R1) |
| Element vector | `name` (C, H, O, N, P, S, charge), `e` (m × 1), `excluded` (metabolite list), `residualFull`, `residualRestricted`, `nUnbalancedFull`, `nUnbalancedRestricted`, `isConserved` (residualFull ≤ 1e-9), `support` | exclusions per R2 |
| Conservation basis | `Z` (m × d), `residual`, `support` per column, `isDense` (support > 0.1·m), `unpivotedMet` per column, `pivotRule` (TPP or TRP) | R3; Z from getNullSpace(N', 0) |
| L row profile | `metIndex`, `isUnpivoted`, `support` | R3 |
| Span result | `element`, `distanceToDense`, `distanceToAll` | R4; tolerance 1e-8 |
| Hypothesis verdict | `model`, `hypothesis` (H1, H2), `verdict` (confirmed, partly confirmed, refuted, not testable), `numbers` | decision rules R4, R5 |
| Element-seed run | `model`, `seed`, `elementSeed` (true/false), `keptElements`, `droppedElements` (with unbalanced-reaction counts), `nRays`, `nullity`, `nnzTotal`, `nnzElementRows`, `maxRowSupport`, `nDenseRows`, `time`, `residual` | R8; same seeds with and without the seed |
| Benchmark | `model`, `nRays`, `raysComplete`, `exactOverRays` (total support, chosen rays, refit residual, MILP status, gap), `upperBound`, `lowerBound` | R6; each labelled |
