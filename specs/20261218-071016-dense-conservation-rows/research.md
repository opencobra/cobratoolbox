# Research: Why the conservation basis has a few dense rows

## R1. Internal network of each model (FR-001)

- **Decision**:
  - **iDopaNeuroC:** N = S(SConsistentMetBool, SConsistentRxnBool) from the model file.
  - **E. coli core:** it has no Booleans. Compute them with `findStoichConsistentSubset` on the model with exchange, demand, sink and biomass reactions removed (selected by `findSExRxnInd`), then take N the same way. Report the Booleans' counts and a certificate (LP m ≥ 1, mᵀN = 0, relative residual).
- **Rationale**: the spec requires selection by Booleans, never by index. For E. coli core they must be computed first. At 72 × 95 this takes seconds.
- **Alternatives**: hand-picking internal reactions by name was rejected (selection by index or by name).

## R2. Element and charge vectors (FR-002, FR-003; CHK007)

- **Decision**:
  - **Element counts:** `computeElementalMatrix(model, mets, false, true)` gives counts of every element present, generic groups included.
  - **Element vectors:** C, H, O, N, P, S, plus charge (`metCharges`, iDopaNeuroC only; E. coli core has no charge field, which is reported).
  - **Exclusions:** a metabolite is excluded from all vectors, and listed, if its formula is empty, contains a non-element symbol (R, X, generic groups) or a non-integer count, or has any count above **1,000 atoms** of one element. The 1,000 cut-off exceeds every defined small metabolite and catches the parse artefacts seen on Harvey (hydrogen 1.5e7).
  - **Conservation residual:** rₑ = maxⱼ |(eᵀN)ⱼ| / maxᵢ eᵢ, on N restricted to reactions whose metabolites are all non-excluded. The number of unbalanced reactions (|(eᵀN)ⱼ| > 1e-9·max e) is reported on the full N and on the restricted N.
  - **Conserved:** a vector is conserved when rₑ ≤ 1e-9 on the full N. Exclusions then make it fail, because excluded metabolites carry no counts.
- **Rationale**: generic and polymer formulas have no exact atom counts. Excluding them explicitly is the only honest choice, and the conservation test on the full N stays strict.
- **Alternatives**:
  - Imputing generic groups (for example R = CH2) was rejected: it would make the vectors conserved by assumption.

## R3. Basis, dense vectors, supports (FR-004; CHK012)

- **Decision**:
  - **Basis:** Z = `getNullSpace(N', 0)`; its residual is the third output.
  - **Support:** the support of a column z is {i : |zᵢ| > 1e-12·max|z|}, the toolbox's relative scale.
  - **Dense:** a column is dense when its support exceeds 10% of the metabolites. The sorted supports are always printed, so any other threshold can be read off.
  - **Unpivoted metabolites:** taken from the same factorisation, `nullS = nullSpaceOperator(N', 1, 0)`. They are p(rank+1:m), and column j of Z corresponds to p(rank+j).
  - **L rows:** the support of each row of `nullS.L` (strictly lower triangular, in pivot order).
- **Rationale**: getNullSpace builds Z from exactly this operator, so the mapping from column to unpivoted metabolite is exact.

## R4. Span distances and decision rule for H1 (FR-005, FR-006; CHK002)

- **Decision**:
  - **Distance to a span:** for each element vector e, d(e, B) = ‖e − B B⁺ e‖₂ / ‖e‖₂, with B⁺ from an orthonormal basis (`orth` on the full matrix; sizes ≤ 1,244 × 105 are small).
  - **Spans measured:** B = the dense columns, and B = all of Z.
  - **Reverse fit:** for each dense column, the fraction of it outside the span of the conserved element vectors.
  - **Independent directions:** r_E = rank of the matrix of conserved element vectors.
- **Decision rule for H1, per model:**
  - **Confirmed:** at least one element vector is conserved; every conserved element vector has d(e, dense) ≤ 1e-8; and the number of dense columns ≤ r_E.
  - **Partly confirmed:** every conserved element vector has d(e, dense) ≤ 1e-8, but the number of dense columns exceeds r_E. The extra dense directions are then not elemental; their element-fit fractions are reported.
  - **Refuted:** some conserved element vector has d(e, dense) > 1e-8, so it needs sparse basis columns to be represented.
  - **Not testable:** no element vector is conserved. The imbalance is then reported instead.
- **Rationale**: H1 claims the dense directions are the element directions. The two inclusions and the count test that claim directly.

## R5. Decision rule for H2; degree; second pivoting rule (FR-007, FR-007a, FR-008; CHK003, CHK013)

- **Decision**:
  - **Degree:** the degree of a metabolite is the number of nonzeros in its row of the internal N.
  - **Per column of Z:** density (support) against the degree of its unpivoted metabolite; Spearman correlation ρ.
  - **Hub rank:** the degree rank (percentile) of each dense column's unpivoted metabolite.
  - **L rows:** support of the L rows of unpivoted metabolites against pivoted ones (medians and maxima).
  - **Second pivoting rule:** factorise again with `lusolOptions = struct('pivot','TRP','Ltol1',1.5)` and recompute the dense columns.
- **Decision rule for H2, per model:**
  - **Confirmed:** every dense column's unpivoted metabolite is in the top 5% by degree, and ρ ≥ 0.5.
  - **Refuted:** ρ ≤ 0, or a majority of the dense columns' unpivoted metabolites are below the median degree.
  - **Partly confirmed:** anything in between.
  - The TRP result is reported beside the verdict. If the dense count or the dense supports change by more than 10%, the order matters; otherwise density is insensitive to the order.
- **Rationale**: H2 claims that the elimination order hands the dense directions to hub rows. Degree rank and correlation test that, and the change of pivoting rule tests the role of order.

## R6. Dense-tail benchmark (FR-010; CHK015)

- **Problem**: find the smallest total support of a set V of non-negative conservation vectors (y ≥ 0, Nᵀy = 0) with W ⊆ span(V), where W is the span of the conserved element vectors.
- **Decision**:
  1. **Extreme rays:** enumerate the extreme rays of the cone C = {y ≥ 0 : Nᵀy = 0} with `lrs` (shipped binary, H-representation, default options), with a 30-minute limit.
  2. **MILP over the rays:** choose a subset of the rays with W ⊆ span(subset) at minimum total support. There is one binary xᵣ per ray, and coefficients λ_{e,r} with Σᵣ λ_{e,r} r = e for each conserved element vector e, and |λ_{e,r}| ≤ M·xᵣ. M comes from the largest coefficient of a least-squares fit on all rays times 10, and is reported. The objective is Σᵣ |supp r|·xᵣ. The search uses gurobi with FeasibilityTol 1e-9, IntFeasTol 1e-9, MIPGap 0 and TimeLimit 1,800 s. The result is checked exactly: the chosen rays are refit by least squares and the residual is reported.
  3. **Labels:**
     - **Exact over extreme-ray sets:** the MILP's optimum. This is only an upper bound over all non-negative sets, because a non-extreme vector can have smaller support than the union of the rays that compose it.
     - **Upper bound:** the total support of the conserved element vectors, which are themselves non-negative conservation vectors.
     - **Lower bound (covering):** |∪ₑ supp(e)|, since the vectors representing e must together cover supp(e).
  4. **If enumeration exceeds the limit** (possible on iDopaNeuroC, where the number of rays is unknown): report only the two bounds, labelled, and flag this at Gate 2.
- **Rationale**: an exact search over all non-negative sets is bilinear (vectors and span coefficients both unknown). Over a finite ray set it becomes a MILP. Stating exactly what is exact keeps the benchmark valid.
- **Alternatives**:
  - Reusing the certified minimum non-negative basis of iDopaNeuroC (feature 20261217-001148) was rejected: it answers a different question (a basis of the whole nullspace), so it is quoted only for comparison.
  - A direct bilinear search was rejected as intractable.
- **Gate 2 decision (spec deviation)**: FR-010 says "computed exactly on both models". The plan delivers "exact over extreme-ray sets" (an upper bound in general) plus valid lower and upper bounds. If lrs does not finish on iDopaNeuroC in 30 minutes, it delivers bounds only. The spec wording must be amended to match if this is approved.

## R8. Element-seeded greedy basis (User Story 4, FR-012, SC-006)

- **Decision**:
  - **No new option:** `greedyExtremeRayBasis` already has `param.initialBasis` (feature 20261025-235131). It keeps supplied non-negative vectors that meet the accuracy target and raise the rank, in supplied order, as the leading rows of `Zpos`, and completes the rest with the default search (LUSOL seed plus pooled completion). The proposal is therefore a call, not a code change.
  - **Seed vectors:** `elementVectors` with a flag for every element present (R2 exclusions unchanged; R and X dropped; charge not used, being signed). Kept if conserved (rₑ ≤ 1e-9 on the full N) and non-zero. Reported: kept elements, dropped elements with their unbalanced-reaction counts, rank of the kept set, and the number of excluded metabolites.
  - **Network passed:** `nModel` = struct with `S = N`, `mets`, `rxns`, `lb`, `ub`, `c = 0`, `b = 0`, and `SConsistentRxnBool = true(n, 1)`. The last field is required: without it the function returns `missingField` and no basis (seen in the pre-spec trial). `param.leftRight = 'left'`, `printLevel = 0`, default solver (gurobi through startup.m).
  - **Runs:** seeds 1, 2, 3 (`rng(seed)` before each call), each with and without `param.initialBasis = E'` (k × m, one vector per row). Reported per run: rays against nullity, `nnz(Zpos)`, `nnz` of the kept element rows (`status.initialBasisKept`), largest row support, dense rows (support > 0.1·m, R3), time, relative residual max|Zpos·N| / max|Zpos|.
- **Rationale**:
  - On E. coli core the default greedy basis already has 238 nonzeros, which feature 20261115-192306 certified as the global minimum over non-negative bases of this N. Any seed can only match or exceed it; the run measures by how much.
  - The element vectors are non-negative left-null vectors but are not, in general, extreme rays: a sparser basis may span them with smaller rays. US4 measures what fixing them as basis rows costs.
- **Alternatives**:
  - A new named option (for example `param.elementSeed`) was rejected for now: it would duplicate `initialBasis` and needs a `src` feature. It is reconsidered only if the findings show a gain.
  - Seeding with the MILP exact mode (`remainingDirections = 'milp'`) was not chosen: it certifies a minimum over bases containing the seed, which answers a different question and is slower.

## R7. Reproducibility and placement (FR-011)

- **Decision**:
  - Scripts are functions with a model name argument (`'ecoli'` or `'dopa'`) and `printLevel`, run with `matlab -batch "cd('<absolute feature folder>'); <script>(...)"` started from the repository root. `startup.m` initialises the toolbox of that working tree (constitution 1.13.0) but changes folder twice, so the `cd` into the feature folder must come in the batch command itself (analysis finding I1).
  - They print `RESULT` lines, and `*-expected.md` records the lines and run times.
  - Diaries and .mat files go to `results/`, which carries its own `.gitignore`.
