# Implementation Review

## Summary

An exploration of why the LUSOL conservation basis has a few dense vectors. It tests H1 (element and charge vectors) and H2 (hubs left unpivoted) on E. coli core and iDopaNeuroC, the scope narrowed at Gate 1, and computes a labelled dense-tail benchmark for feature 20261217-001148. Read-only scripts and findings live in the feature folder; no `src/` or `test/` change.

## Embedded Core Commands Completed

- constitution: checked (1.12.0)
- specify: spec.md
- clarify: auto, 5 recorded, none blocking
- checklist: requirements.md 16/16; evidence.md 21/21 after the plan
- plan: plan.md, research.md R1–R7, data-model.md, quickstart.md (no contracts: nothing exposed)
- tasks: tasks.md, T001–T015
- analyze: below (inline, read-only)

## Cross-Artifact Analysis Summary

| ID | Class | Location | Finding | Action |
|---|---|---|---|---|
| A1 | should-fix (decision) | spec FR-010 vs research R6 | FR-010 says the benchmark is "computed exactly on both models". The plan can only make it exact over extreme-ray sets, which is an upper bound over all non-negative sets, and gives bounds only if lrs does not finish on iDopaNeuroC in 30 min | Gate 2: approve R6 and amend FR-010's wording to "exact over extreme-ray sets, with valid upper and lower bounds" |
| A2 | acceptable | research R2 | E. coli core has no charge field, so charge is tested on iDopaNeuroC only | reported as missing (edge case in the spec) |
| A3 | acceptable | research R4 | if neither model is element-balanced, H1 is "not testable" rather than decided | the decision rule covers it, and the imbalance is reported |
| A4 | acceptable | plan, Dependency minimisation | gurobi is needed for the benchmark MILP only | justified; everything else runs without it |
| A5 | fixed | tasks T007 | Spearman correlation would have needed the Statistics Toolbox | now computed in base MATLAB |
| A6 | fixed | tasks | FR-001, FR-003, FR-004 and FR-005 were not cited | IDs added to T002, T004, T005 |
| A7 | deferred | spec Scope | Harvey | later slice (Gate 1) |

**Coverage:**
- Every FR (FR-001–FR-011, FR-007a) and SC (SC-001–SC-005) maps to at least one task.
- No constitution conflict.
- No CRITICAL finding.

## Proposed Implementation Scope

- **Tasks proposed:** T001–T015.
- **First independently testable slice:** T001–T006, the H1 verdict on E. coli core.
- **Files likely to change** (all new, in the feature folder): `loadInternalNetwork.m`, `elementVectors.m`, `analyseDenseRows.m`, `denseTailBenchmark.m`, `analyseDenseRows-expected.md`, `denseTailBenchmark-expected.md`, `findings.md`, `results/.gitignore`, the receipt, `tasks.md`, `human-loop.md`.
- **Files that should NOT change:** anything outside `specs/20261218-071016-dense-conservation-rows/`.

## Tests and Validation Expected (narrowest first)

1. `analyseDenseRows('ecoli', 1)`: RESULT lines, under 1 min.
2. `analyseDenseRows('dopa', 1)`: under 5 min.
3. `denseTailBenchmark('ecoli'|'dopa', 1)`: up to 30 min each.
4. Code checker on the four scripts.
5. A rerun reproduces the expected files.
6. `git status --short` shows the feature folder only.

## Blocking Issues

None.

## Acceptable Risks

- lrs may not finish on iDopaNeuroC. The benchmark there is then bounds only, labelled as such.
- E. coli core's formulas may leave some elements unbalanced. Those vectors are then reported as not conserved.

## Human Approval

- Approved: yes
- Approved option: Approve all (Recommended)
- Approved tasks/scope: T001–T015; FR-010 amended per R6
- Required implementation invocation per constitution: `/speckit-implement` or the agent-assign pipeline
- Date (UTC): 2026-12-18
