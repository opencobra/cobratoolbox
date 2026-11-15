# Human Loop State

## Current State
- Status: Bundle 2 done except Gate 2; waiting for the Harvey baseline (T001), which sets the SC-001 margin
- Active feature directory: specs/20261114-235801-sparse-left-nullspace-basis
- Last completed bundle: 1 (requirements; branch from develop 7c037df16)
- Source code modified by this workflow: no

## Core Command Ledger
- constitution: checked
- specify: invoked 2026-11-14
- clarify: invoked 2026-11-15 (3 Q: on by default; at most 2x time; SC-001 margin set at Gate 2 from measurement)
- checklist: checklists/requirements.md (from specify)
- plan: invoked 2026-11-15 (R0-R7 with prototypes: ecoli exact 238; Recon3D 42,233 -> about 34,560)
- tasks: invoked 2026-11-15 (17 tasks)
- analyze: invoked 2026-11-15 (0 critical, 1 high C1, 1 medium U1, 3 low)
- implement:

## Human Decisions
| Date (UTC) | Gate | Option chosen | Consequence |
|---|---|---|---|
| 2026-11-15 | clarify | Default "On by default"; time "At most 2x (Recommended)"; target "Measure, then set (Recommended)" | FR-005 default ON with a CHANGE OF DEFAULT note; SC-005/SC-007 2x; SC-001 margin fixed at Gate 2 |
| 2026-11-15 | Gate 1 | continue (per the user's "run Bundle 1 ... then Bundle 2 to Gate 2") | Bundle 2 started |
| 2026-11-14 | — | "Follow up feature tested on Harvey to aim for the most sparse nonnegative left null space basis." | New feature; Bundles 1-2 to Gate 2; commits deferred to one per bundle, as in the previous feature |

## Approved Implementation Scope
- Approved: no
- Scope:
- Tasks approved:
- Tasks deferred:
- Files allowed:
- Files not allowed:

## Pointers
- Implementation receipt(s): (none yet)
- Implementation review: specs/20261114-235801-sparse-left-nullspace-basis/implementation-review.md

## Open Risks and Ambiguities
- Finding the sparsest independent ray at each step is a cardinality problem. On Harvey, the existing exact
  tools take hours per call.
- The prepared Harvey instance depends on code in the variationalKinetics repository.
