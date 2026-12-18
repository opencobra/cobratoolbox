# Feature Specification: Why the conservation basis has a few dense rows

**Feature Branch**: `20261218-071016-dense-conservation-rows` (created from `develop` 028c99502; developed in the main checkout, see human-loop.md)

**Created**: 2026-12-18

**Status**: Draft (amended 2026-12-18: User Story 4)

**Input**: User description: "Why is it that stoichiometric matrices seem to have the characteristic of a few dense rows of L?" followed by "That is a new speckit exploration" (maintainer, 2026-12-18). Hypotheses and models as stated in the human-loop request of the same day.

**Scope (Gate 1, 2026-12-18)**: E. coli core and the iDopaNeuroC stoichiometrically consistent subset only. Harvey's internal network is deferred to a later slice, which will reuse these scripts.

**Amendment (2026-12-18, after Gate 2)**: User Story 4 added at the maintainer's request ("If we count the number of atoms of each element in each metabolite, we could create a set of nonnegative left null space bases. Then the remaining bases could be computed greedily. Try that approach as a new option." then "Speck kit auto"). Gate 2 is re-run for the amended scope.

**Kind**: exploration. Deliverables are read-only analysis scripts and a findings document in the feature folder. No change to `src/` or `test/` is in scope; a change found necessary becomes a separate feature.

## Background

- The left-nullspace (conservation) basis that the toolbox computes from a stoichiometric matrix with LUSOL has mostly sparse vectors and a few dense ones. Feature 20261217-001148 (on hold), `exploration/findings.md` measured (each vector has one entry per metabolite):
  - iDopaNeuroC consistent subset, 1,244 metabolites, nullity 105: densest vectors 951, 918, 818, 806;
  - Recon3T, 5,795 metabolites, nullity 236: 5,282, 4,870;
  - Harvey's internal N, 57,983 metabolites, nullity 2,218: three vectors of about 47,700, then 8,462.
- The densest non-negative bases found have more dense vectors: 11 of about 47,000 on Harvey. On iDopaNeuroC a certified optimum still needs vectors of 1,026, 950 and 889 nonzeros.
- Finding 6 of that feature: Harvey's dense non-negative rays are not element balances. Element-count vectors leave 71–84% of each ray unexplained, and the weights are mass-like. Some formulas parse to hydrogen counts up to 1.5e7.
- Two candidate explanations were offered to the maintainer:
  - **H1 (chemistry):** in an element-balanced network, each element count vector and the charge vector are conservation vectors. Their support is every metabolite containing that element, so any basis must span dense directions, and there are only a few of them.
  - **H2 (elimination order):** the factorisation leaves hub metabolites (H+, H2O, ATP/ADP, NAD(H), Pi, CO2) to the end; their rows fill in; and the rows left unpivoted, which define the conservation vectors, are those hubs.

## Clarifications

### Session 2026-12-18

Auto mode: no blocking ambiguity; the recommended option was taken for each of these.

- Q: Which basis do the dense-vector questions concern? → A: The signed basis the toolbox computes with LUSOL. The non-negative bases already recorded by feature 20261217-001148 are quoted for comparison and are not recomputed.
- Q: How is "distance to the span" measured? → A: The relative least-squares residual ‖v − Pv‖₂ / ‖v‖₂, where P is the orthogonal projection onto the span of the chosen basis vectors.
- Q: The question was about dense rows of L: are they reported directly? → A: Yes. The support of each row of the factor L is reported for the unpivoted metabolites and for the pivoted ones, next to the density of the basis vectors.
- Q: What if a network is not exactly element-balanced? → A: The imbalance is reported (FR-003), and the distance to the span is still reported, as the part of the element vector the conservation basis cannot represent. A vector is called conserved only when its relative residual is ≤ 1e-9.
- Q (Gate 2): Can the benchmark be exact over all non-negative sets? → A: No; it is exact over extreme-ray sets (research R6), with valid upper and lower bounds; bounds only where the rays cannot be enumerated in 30 minutes. FR-010 amended accordingly.
- Q (amendment): Is the element-seeded basis a new option in the toolbox? → A: No. `greedyExtremeRayBasis` already completes a supplied non-negative partial basis (`param.initialBasis`), so User Story 4 is answered with a feature-folder script and no `src/` change. Whether to add a named option is decided from its findings, as a separate feature.
- Q (amendment): Which element vectors seed the basis? → A: FR-002's vectors, with its exclusion rule unchanged, extended to every element present in the formulas except the generic symbols R and X; charge is not used, because it is signed. Excluded metabolites carry 0. A vector seeds the basis only if it is exactly conserved (FR-003, residual ≤ 1e-9) and non-zero. The pre-spec trial zeroed only metabolites without a formula, so its numbers may differ slightly.
- Q: How is the benchmark of FR-010 obtained where an exact search is too large? → A: The exact smallest total support (by mixed-integer search) on E. coli core and iDopaNeuroC. Where an exact search is too large (Harvey, later slice), an upper bound from the supports of the conserved element vectors themselves, which are non-negative, and a lower bound from covering: any set of vectors spanning an element vector must together cover its support, so the total support is at least the size of the union of the conserved element vectors' supports. Each is stated as an upper or a lower bound.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Is the dense tail forced by element conservation? (Priority: P1)

The maintainer wants to know whether the few dense conservation vectors are the element (and charge) balances of the network, or are spanned by them, and therefore cannot be avoided by any basis.

**Why this priority**: it decides whether further work on sparser bases (feature 20261217-001148) can succeed for the dense tail, and gives that feature its benchmark.

**Independent Test**: for one model, build the element and charge vectors, check that they are conservation vectors of the network, and check whether they lie in the span of the dense basis vectors.

**Acceptance Scenarios**:

1. **Given** a model's internal network and its metabolite formulas, **When** the element vectors are built, **Then** the findings report, per element and for charge, how far the vector is from being conserved (relative residual) and how many reactions are unbalanced in it.
2. **Given** the element vectors that are conserved, **When** they are compared with the basis, **Then** the findings report, per vector, the relative distance to the span of (a) the dense basis vectors and (b) the whole basis, and its support size against the dense vectors' support sizes.
3. **Given** the comparison, **When** the number of independent conserved element directions is set against the number of dense basis vectors, **Then** the findings state whether H1 explains the count, and what is left over.

---

### User Story 2 - Does the elimination order put the hubs last? (Priority: P2)

The maintainer wants to know whether the dense vectors come from the order in which the factorisation eliminates metabolites, namely hubs left unpivoted with filled-in rows.

**Why this priority**: separates a property of the chemistry from a property of the algorithm. If density is produced mainly by the order, a different order could reduce it in the signed basis.

**Independent Test**: for one model, list the unpivoted metabolites and the metabolites carrying each dense vector's largest entries, and compare with metabolite degree (number of reactions).

**Acceptance Scenarios**:

1. **Given** the factorisation, **When** its unpivoted metabolites are listed, **Then** the findings give their degrees and their degree ranks, and say whether the named hubs are among them.
2. **Given** each basis vector, **When** its density is set against the degree of the metabolite that defines it, **Then** the findings report the rank correlation and the degrees of the metabolites defining the dense vectors.
3. **Given** a second elimination with a different pivoting rule, **When** the basis is recomputed, **Then** the findings report whether the number and size of dense vectors change.

---

### User Story 3 - Does the picture hold on both models? (Priority: P3)

The maintainer wants the answers of stories 1 and 2 on two models of different size.

**Why this priority**: one model could be special, for example in the quality of its formulas.

**Independent Test**: the same report is produced for each model.

**Acceptance Scenarios**:

1. **Given** E. coli core and the iDopaNeuroC consistent subset, **When** the analysis runs on each, **Then** the findings give one table per hypothesis with one row per model.

Deferred (Gate 1): Harvey's internal network, as a later slice.

---

### User Story 4 - Does seeding the greedy basis with element vectors make it sparser? (Priority: P4)

The maintainer proposed building the non-negative conservation basis from the element-count vectors first and completing the rest greedily.

**Why this priority**: if it gave a sparser non-negative basis, it would be a new option for feature 20261217-001148; if not, the reason is evidence on H1.

**Independent Test**: for one model, compute the non-negative basis with and without the element seed and compare the two.

**Acceptance Scenarios**:

1. **Given** a model's internal network, **When** the element vectors are built for the seed, **Then** the findings list the elements kept (conserved and non-negative), the elements dropped with their number of unbalanced reactions, and the number of metabolites without a formula.
2. **Given** the kept element vectors as the starting basis and the toolbox's default greedy completion, **When** the basis is completed with 3 random seeds, **Then** the findings report, against the default greedy basis with the same seeds: rays found against the nullity, total nonzeros, nonzeros of the element rows, largest row support, dense rows (FR-004 threshold), time and relative residual.
3. **Given** the comparison, **When** the totals differ, **Then** the findings state whether the seed made the basis sparser, and relate the result to the certified minimum where one is known (E. coli core) and to H1.

### Edge Cases

- **Missing or generic formulas**: a metabolite with no formula, or with generic groups (R, X) or polymer counts, cannot give element counts. The findings must say how many there are per model and exclude them explicitly.
- **Absurd counts**: implausible atom counts (Finding 6: hydrogen up to 1.5e7) are reported and excluded explicitly, not silently.
- **Unbalanced networks**: if a network is not element-balanced, its element vectors are not conservation vectors. The findings then report the imbalance, not a span test.
- **Dependent element vectors**: element vectors can be linearly dependent on the network, for example H and O tied through water. The count of independent directions is reported, not the number of elements.
- **Charge**: charge may be missing; it is reported when present.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The internal network of each model MUST be selected by its stoichiometric-consistency Booleans (metabolites and reactions), never by index.
- **FR-002**: For each model, element count vectors MUST be produced for C, H, O, N, P and S, plus charge where available, restricted to the selected metabolites. Metabolites excluded for missing, generic or implausible formulas MUST be counted and listed.
- **FR-003**: For each element vector, the findings MUST report its relative conservation residual (max over reactions of the imbalance, relative to the vector's largest entry) and the number of unbalanced reactions.
- **FR-004**: The conservation basis MUST be the signed basis the toolbox computes for the network with LUSOL, with its accuracy (relative residual) reported. Its dense vectors MUST be defined by a stated threshold (default: support above 10% of the metabolites) that is reported with each result.
- **FR-005**: For each element vector (conserved or not), the findings MUST report its relative least-squares distance ‖v − Pv‖₂/‖v‖₂ to the span of the dense vectors and to the span of the whole basis, and its support size. A vector is conserved when its relative residual (FR-003) is ≤ 1e-9.
- **FR-006**: The findings MUST report the number of independent conserved element directions and compare it with the number of dense basis vectors.
- **FR-007**: The findings MUST list the unpivoted metabolites of the factorisation with their degrees, and the rank correlation between basis-vector density and the degree of the metabolite defining it.
- **FR-007a**: The findings MUST report the support of each row of the factor L, for the unpivoted metabolites and for the pivoted ones, beside the basis-vector densities.
- **FR-008**: The findings MUST report the dense vectors under a second pivoting rule (rook pivoting) for both models.
- **FR-009**: Each hypothesis MUST be marked confirmed, refuted or partly confirmed per model, with the numbers that decide it.
- **FR-010**: The findings MUST state a benchmark for the dense tail that feature 20261217-001148 can use. It is the smallest total support of a set of non-negative conservation vectors spanning the conserved element directions: computed exactly over sets of extreme rays (an upper bound over all non-negative sets) on each model where the rays can be enumerated within 30 minutes, and also bounded above by the total support of the conserved element vectors and below by the size of the union of their supports (every metabolite of an element vector must be covered by some spanning vector), so that the bounds can later be used where an exact search is too large. Each number is labelled exact, upper bound or lower bound.
- **FR-012**: For User Story 4, the non-negative basis MUST be computed by `greedyExtremeRayBasis` in left mode on the internal network, once with default parameters and once with the kept element vectors supplied as `param.initialBasis`, for 3 random seeds per model, and the quantities of US4 scenario 2 MUST be reported for every run.
- **FR-011**: Every script MUST be re-runnable from the feature folder and print the numbers the findings quote. Expected outputs MUST be recorded.

### Key Entities

- **Internal network**: the stoichiometric matrix restricted to consistent metabolites and reactions.
- **Element vector**: one entry per metabolite, the count of one element (or the charge).
- **Conservation basis**: the vectors computed by the toolbox whose product with the network is zero; dense vectors are those above the stated support threshold.
- **Unpivoted metabolite**: a metabolite whose row the factorisation left unpivoted; one per conservation basis vector.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: For both models, both hypotheses are marked confirmed, refuted or partly confirmed, each with the numbers that decide it.
- **SC-002**: For each model, every conserved element vector has a reported distance to the dense-vector span and to the whole-basis span. A vector counts as "in the span" when that distance is ≤ 1e-8.
- **SC-003**: The benchmark of FR-010 is stated as a number per model, with the method that produced it.
- **SC-004**: The analysis of each model completes within 5 minutes, the exact benchmark search within 30 minutes per model.
- **SC-005**: No file outside the feature folder is changed.
- **SC-006**: For both models, the element-seeded and default bases are compared on the same seeds, every basis is complete (rays = nullity) with relative residual ≤ 1e-9, and the findings state whether seeding lowered the total nonzeros.

## Assumptions

- iDopaNeuroC and E. coli core are available as used in feature 20261217-001148.
- The conservation basis is taken from the toolbox as merged on `develop` (accurate LUSOL storage, feature 20261217-190153).
- The 10% density threshold is a default. Results are also shown as the sorted support sizes, so a different threshold can be read off.

## Traceability

- Question: maintainer, 2026-12-18 (this conversation).
- Prior evidence: `specs/20261217-001148-sparse-conservation-completion/exploration/findings.md` (on the main checkout, untracked), Finding 6 and the LUSOL density table.
