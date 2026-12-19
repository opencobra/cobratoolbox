# Findings: why the conservation basis has a few dense rows

Feature 20261218-071016-dense-conservation-rows, 2026-12-18. Every number below is printed by a script in this folder; the lines are recorded in `analyseDenseRows-expected.md`, `denseTailBenchmark-expected.md` and `elementSeedGreedy-expected.md`. Decision rules: research R4 (H1) and R5 (H2).

## Summary

- **The dense columns of the LUSOL conservation basis are not the element balances.** On E. coli core, where all six element vectors are exactly conserved, every one of them is 0.75 to 0.99 (relative distance) away from the span of the 5 dense columns, and each dense column is 44% to 73% outside the span of the element vectors. H1 is **refuted** there. On iDopaNeuroC no element vector is conserved on the full consistent network, so H1 is **not testable** under its rule.
- **The dense columns are defined by hub metabolites that the factorisation leaves unpivoted.** On iDopaNeuroC all 6 dense columns belong to hubs in the top 2% by degree (h2o, h, atp, pi in the cytosol; coa, accoa in the mitochondrion), and column density correlates with the defining metabolite's degree (Spearman ρ = 0.63): H2 **confirmed**. On E. coli core the 5 dense columns belong to h, h2o, pi, co2 and pep (percentiles 80.6 to 98.6), ρ = 0.46: H2 **partly confirmed**.
- **The pivoting rule changes the dense tail.** Threshold rook pivoting gives 7 dense columns instead of 5 on E. coli core, and 18% more dense nonzeros on iDopaNeuroC. The dense tail is therefore partly an artefact of elimination order, not a fixed property of the network.
- **Seeding the non-negative greedy basis with element vectors does not make it sparser** (User Story 4): +30% nonzeros on E. coli core, +2 nonzeros per seed on iDopaNeuroC.
- **Benchmark (E. coli core):** spanning the six element directions with extreme rays costs exactly 238 nonzeros, and the optimal set uses 11 rays, the whole nullity (a set of fewer rays was not found, but its absence is not proven; see below). This equals the certified minimum of a complete non-negative basis. On iDopaNeuroC the benchmark does not apply (nothing conserved to span) and the ray enumeration did not finish in 30 minutes.

## H1: are the dense columns forced by element conservation? (SC-001, SC-002)

| Model | Conserved element vectors (r_E) | Dense columns | Max distance, conserved element to dense span | Distance to whole basis | Verdict |
|---|---|---|---|---|---|
| E. coli core | C, H, O, N, P, S (6); no charge field | 5 (supports 57, 56, 55, 54, 51 of 72) | 0.992 | ≤ 1.95e-15 | **refuted** |
| iDopaNeuroC | none | 6 (951, 918, 818, 806, 517, 399 of 1,244) | n/a | n/a | **not testable** |

Span distances of every element vector (‖e − QQᵀe‖/‖e‖):

| Model | Vector | Conserved | Support | To dense span | To whole basis |
|---|---|---|---|---|---|
| E. coli core | C | yes | 62 | 0.935 | 1.0e-15 |
| | H | yes | 68 | 0.948 | 1.0e-15 |
| | O | yes | 68 | 0.746 | 1.1e-15 |
| | N | yes | 16 | 0.972 | 1.2e-15 |
| | P | yes | 29 | 0.826 | 9.5e-16 |
| | S | yes | 3 | 0.992 | 2.0e-15 |
| iDopaNeuroC | C | no (58 reactions unbalanced) | 1,089 | 0.672 | 0.132 |
| | H | no (100) | 1,125 | 0.667 | 0.152 |
| | O | no (86) | 1,121 | 0.702 | 0.194 |
| | N | no (33) | 746 | 0.738 | 0.086 |
| | P | no (43) | 367 | 0.683 | 0.144 |
| | S | no (13) | 227 | 0.753 | 0.102 |
| | charge | no (80) | 792 | 0.679 | 0.279 |

- **E. coli core:** the element vectors lie in the conservation space (distance ~1e-15) but need the sparse columns to be represented, and the dense columns are mostly not elemental (fractions outside the element span: 0.73, 0.44, 0.52, 0.53, 0.62). There are fewer dense columns (5) than element directions (6). Chemistry does not explain the dense tail.
- **iDopaNeuroC:** 89 metabolites cannot give element counts (82 with generic groups R, X or FULLR; 4 dolichol phosphates with more than 1,000 atoms of one element; 3 CE1554 without formula). With their counts at 0, no element is conserved on the full network. On the 1,571 reactions that avoid them, C, H, N and P are exactly balanced, so the imbalance comes from the excluded metabolites, not from the reactions themselves. An H1 test on iDopaNeuroC therefore needs complete formulas for those metabolites (outside this feature).

## H2: does the elimination order put the hubs last? (SC-001)

| Model | Unpivoted metabolites of the dense columns (degree percentile) | ρ (density vs degree) | Below median degree | L rows: unpivoted median / max vs pivoted | TRP dense columns (total support) | Verdict |
|---|---|---|---|---|---|---|
| E. coli core | co2 (86.1), pep (80.6), h2o (97.2), h (98.6), pi (88.9) | 0.459 | 0 of 5 | 8 / 26 vs 1 / 12 | 7 (340, vs 273 with TPP) | **partly confirmed** |
| iDopaNeuroC | accoa[m] (98.0), coa[m] (99.0), h2o[c] (99.8), h[c] (99.9), atp[c] (99.8), pi[c] (99.7) | 0.630 | 0 of 6 | 2 / 263 vs 1 / 63 | 6 (5,192, vs 4,409) | **confirmed** |

- Every dense column belongs to a high-degree metabolite; none is below the median degree. On E. coli core the rule's thresholds (all in the top 5%, ρ ≥ 0.5) are narrowly missed, by co2, pep and pi, and by ρ.
- Unpivoted rows of L are denser than pivoted ones (medians 8 vs 1 and 2 vs 1; maxima 26 vs 12 and 263 vs 63): the hubs' rows fill in, as H2 states.
- Only 6 of 12 (E. coli core) and 9 of 51 (iDopaNeuroC) hub-named metabolites are unpivoted; the others are pivoted and define no column.
- Changing the pivoting rule from threshold partial (TPP, Ltol1 10) to threshold rook pivoting (TRP, Ltol1 1.5) leaves the rank and accuracy unchanged (residuals 3e-16, 1e-15) but makes the dense tail larger on both models. Density depends on the elimination order; TPP is the sparser of the two here.

## User Story 4: element-seeded greedy basis (SC-006)

The seed is the set of conserved element vectors (research R8), supplied as `param.initialBasis` to `greedyExtremeRayBasis`; the default search completes the basis.

| Model | Seed vectors (nonzeros) | Default greedy, total nonzeros (seeds 1-3) | Seeded, total nonzeros | Change | Dense rows default / seeded | Sparser |
|---|---|---|---|---|---|---|
| E. coli core | C, N, O, H, P, S (246) | 238, 238, 238 | 310, 310, 310 | +30.3% | 5 / 6 | no |
| iDopaNeuroC | Na, F, K, Ca, Cl, Fe, Se, I (19) | 4,608, 4,637, 4,640 | 4,610, 4,639, 4,642 | +2 each | 5 / 5 | no |

Every basis is complete (11/11, 105/105 rays) with residual ≤ 2.6e-16.

- **E. coli core:** 238 is the certified minimum over non-negative bases of this network (feature 20261115-192306), so no seed can beat it. The six element vectors alone have 246 nonzeros, more than the whole minimum basis; fixing them as basis rows costs 72 nonzeros and adds a dense row.
- **iDopaNeuroC:** only small ion and trace-element vectors qualify. They replace rays of similar size and leave the 5 dense rows (largest 1,059 to 1,062) untouched. The dense non-negative rows are therefore not element balances here either, in agreement with Finding 6 of feature 20261217-001148 on Harvey.
- **Conclusion:** the proposal does not give a sparser basis and should not become a toolbox option. `param.initialBasis` remains available for anyone who needs element vectors in the basis for another reason.

## Dense-tail benchmark (FR-010, SC-003)

| Model | Element directions spanned | Extreme rays | Exact over extreme-ray sets | Rays chosen | Upper bound (element vectors' support) | Lower bound (covering) |
|---|---|---|---|---|---|---|
| E. coli core | C, H, O, N, P, S | 54 (complete) | **238** (MILP optimal, refit 3.7e-16, big-M 701) | 11 | 246 | 72 |
| iDopaNeuroC | none conserved | ≥ 112 (incomplete at 1,800 s) | not applicable | — | not applicable | not applicable |

- "Exact over extreme-ray sets" is exact among sets of extreme rays and an upper bound over all sets of non-negative conservation vectors (research R6).
- On E. coli core the support-optimal set uses all 11 directions of the nullity: no set of rays spans the six element directions with fewer than 238 nonzeros, so none is cheaper than a full minimum basis.
- **Why 11 rays for 6 elements** (post-closure check, `whyElevenRays.m`, 2026-12-19). The element vectors span 6 dimensions, but that subspace is not aligned with any 6 rays (minimal moieties). Each element vector is a weighted sum over moieties, and together the six use every one of the 11 support-optimal rays: H uses 10, O 8, C 6, N 5, P 5, S 1; no ray is unused. Supports sum to 238 (cofactor rays 18, dense rays 220). Minimising the number of rays instead of their support also gave 11 rays (support 257), but that MILP stopped at its 600 s limit, so fewer than 11 rays is not ruled out. Big-M did not bind: the largest coefficient is 74, and M = 1e5 gives the same 238 with 11 rays.

  | Ray | Support | Moiety (largest entry) | C | H | O | N | P | S |
  |---|---|---|---|---|---|---|---|---|
  | 1 | 2 | ubiquinone (q8) | 49 | 74 | 4 | | | |
  | 2 | 2 | NAD (nad) | 21 | 27 | 14 | 7 | 2 | |
  | 3 | 6 | amide/amino group (gln-L) | | 9.5 | | 2 | | |
  | 4 | 2 | NADP (nadp) | 21 | 26 | 17 | 7 | 3 | |
  | 5 | 3 | adenylate (adp) | 10 | 10 | 5 | 5 | 1 | |
  | 6 | 3 | CoA (accoa) | 21 | 32 | 16 | 7 | 3 | 1 |
  | 7 | 45 | dense (fru[e]) | | 12 | | | | |
  | 8 | 21 | dense (13dpg) | | 3 | 8 | | 2 | |
  | 9 | 52 | dense (s7p) | 7 | | 3.5 | | | |
  | 10 | 50 | dense (fru[e]) | | −3 | | | | |
  | 11 | 52 | dense (cit) | | 4 | 4 | | | |

  Coordinates are in rays scaled to a largest entry of 1. On the cofactor rays they are the atom counts of the moiety. On the dense rays they are not literal counts (9.5, 3.5, −3): H appears with both signs, so the dense rays carry element mass only in combination. For feature 20261217-001148 this means: on a network where elements are conserved, a sparse basis cannot isolate the element directions in a few dense vectors; they are spread over the whole basis.

## Comparison with feature 20261217-001148

- The LUSOL dense tail recorded there for iDopaNeuroC (951, 918, 818, 806) is reproduced exactly here, followed by 517 and 399.
- The certified non-negative basis of iDopaNeuroC recorded there still needs vectors of 1,026, 950 and 889 nonzeros; the default greedy basis here has its largest row at 1,059 to 1,062, with 5 dense rows.
- Finding 6 there (Harvey's dense non-negative rays are not element balances) holds on both models here, for the signed LUSOL basis and for the non-negative greedy basis.

## What this means for the dense tail (feature 20261217-001148)

1. The dense tail is not forced by element conservation. A sparser basis is not ruled out by chemistry.
2. The dense columns of the signed basis are produced by hubs left unpivoted, and their size depends on the pivoting rule. A pivoting strategy that pivots hubs early, or a post-processing that recombines hub-defined columns, is the lever for the signed basis.
3. For the non-negative basis, seeding with element vectors is not a lever (User Story 4). The exact benchmark on E. coli core says the minimum basis is already the cheapest way to span the elements.
4. Testing H1 on a genome-scale model needs complete formulas for its generic and polymer metabolites; until then the element directions are not conservation vectors of the full consistent network.

## Limits

- Two models only (Gate 1). Harvey is deferred.
- Thresholds are defaults (dense = support above 10% of metabolites; span tolerance 1e-8); sorted supports are printed so another threshold can be read off.
- The iDopaNeuroC ray enumeration did not finish in 30 minutes.
