# Implementation Review

## Summary

Replace the three stored-basis comparisons in the greedyExtremeRayBasis tests (bias off,
reproduction, iDopaNeuroC 1b) with property checks every valid non-negative nullspace basis
satisfies (`checkNullspaceBasis` = valid; rank = rays = nullity; every LP-search ray extreme),
same-session determinism, and five negative controls; delete the three reference `.mat` files and
the helpers built for them; comment the two remaining exact comparisons of computed rays (F2, F4)
with why the cone leaves no other choice. Test files only.

Research measured all seven configurations on R2026a: every basis is `valid`, every ray extreme,
minimum entry exactly 0, a second seeded call identical, at most 2.8 s extra (research R3).

## Embedded Core Commands Completed

- constitution: checked (v1.11.0)
- specify: spec.md; clarification FR-005 = B; user input on integer non-uniqueness -> FR-014
- clarify: resolved in session (recorded in spec.md "Clarifications")
- checklist: checklists/requirements.md, all pass
- plan: plan.md, research.md (R1-R10), data-model.md, contracts/assertValidBasis.md, quickstart.md
- tasks: tasks.md, 29 tasks
- analyze: 0 critical, 1 high (C1), 3 medium (I1, A1, G1), 4 low (I2, D1, U1, U2)

## Cross-Artifact Analysis Summary

| ID | Severity | Finding | Proposed fix (before implementation) |
|---|---|---|---|
| C1 | should-fix | T007/T013 call `assertValidBasis` from a wrapper, but it is a local function | tasks: verify via an extracted byte-identical copy in `verification/` |
| I1 | should-fix | FR-002/edge case ask a non-negativity tolerance; `Zpos` is exactly >= 0 | spec: exact for `Zpos` (clipped at zero); `Z` is not judged |
| A1 | should-fix | FR-005 literally covers every search-only section; tasks cover the 3 rewritten | spec: narrow to the sections this feature rewrites |
| G1 | should-fix | nullity-0 and incomplete-run edge cases untested | tasks: add both to T007 |
| I2 | acceptable | SC-006 omits `CLAUDE.md` pointer and `.specify/feature.json` | spec: allow them |
| D1 | acceptable | research timing probe used `evalc` | T001 re-measures without it; R7 uses T001 |
| U1 | acceptable | without gurobi gating, glpk (known defect) would fail these sections like every other search section | note in header (T024) |
| U2 | acceptable | R7 baseline times pending | T001 |

## Proposed Implementation Scope

- Tasks proposed: T001-T029, after the C1/I1/A1/G1/I2 edits to spec.md and tasks.md and a re-run of analyze
- First independently testable slice: Phases 1-3 (T001-T013, US1): both tests pass with no stored basis
- Files likely to change: `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m`,
  `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasisResume.m`; deleted:
  `greedyBiasOffBaseline.mat`, `greedyReproductionReference.mat`, `greedyIDopaNeuroCLeftBaseline.mat`
  (same folder); this feature's `specs/` folder
- Files that should NOT change: everything under `src/` (notably `greedyExtremeRayBasis.m`,
  `checkNullspaceBasis.m`); other tests; earlier features' `specs/` folders; `greedySparseFixture.mat`,
  `greedyRecon3TfullRankFR.mat`

## Tests and Validation Expected

1. `testGreedyExtremeRayBasisResume` by name (narrowest; includes iDopaNeuroC with `papers`)
2. `testGreedyExtremeRayBasis` by name
3. `testCheckNullspaceBasis` by name (oracle unchanged)
4. SC-004 permuted/rescaled check; SC-005 timing vs T001; `known_defects.py --check`; `git diff --stat`
5. CI (R2024b, gurobi 12) on the PR, after implementation

## Blocking Issues

None blocking. C1 would stall T007/T013 if not fixed first.

## Acceptable Risks

- The iDopaNeuroC section is skipped where `papers` is absent (unchanged behaviour).
- The bias-off and reproduction sections now run with any LP solver (FR-009); glpk fails them as it
  fails every search section (documented known defect).

## Re-analysis after fixes (2026-12-14)

C1, I1, A1, G1, I2 applied to spec.md and tasks.md (T001, T007, T013 changed); re-check: 0 critical,
0 high, 0 medium. New acceptable risk: `testGreedyExtremeRayBasis` failed once locally on unmodified
`develop` (600 s, time-budget assertion; research R7); T001 must show both tests pass in a fresh
session before any edit, else stop and report.

## Human Approval

- Approved: yes (intent), pending the constitution's implementation invocation
- Approved option: "Fix findings, then approve" (Gate 2)
- Approved tasks/scope: all, T001-T029, as revised
- Required implementation invocation per constitution: `/speckit-implement`, or the agent-assign pipeline (`/speckit-agent-assign-assign` -> `-validate` -> `-execute`), or the exact override phrase
- Date (UTC):
