# Human Loop State

## Current State
- Status: closed (Gate 3: accepted, merged into local develop as 81a62532b; not pushed)
- Active feature directory: specs/20261114-195926-greedy-orthogonal-directions
- Last completed bundle: 3 (approved implementation)
- Source code modified by this workflow: yes (greedyExtremeRayBasis.m, two tests, one fixture)

## Core Command Ledger
- constitution: checked
- specify: invoked (2026-11-14)
- clarify: invoked 2026-11-14 (2 Q: bias on by default; SC-002 benchmark = Recon3D with tight maxNewBasisTime)
- checklist: checklists/requirements.md (from specify; all items pass)
- plan: invoked 2026-11-14 (R1 measured: tail median 81 LP solves for 26 rays)
- tasks: invoked 2026-11-14 (18 tasks)
- analyze: invoked 2026-11-14 (0 critical, 1 medium I1, 5 low)
- implement: invoked 2026-11-14 (`/speckit-implement`); receipt below

## Human Decisions
| Date (UTC) | Gate | Option chosen | Consequence |
|---|---|---|---|
| 2026-11-14 | — (specify) | Bias "On by default (Recommended)" | FR-006: default ON, documented change of default numerical behaviour; a param turns it off |
| 2026-11-14 | clarify | SC-002 benchmark: "Recon3D, tight budget (Recommended)" | Harvey excluded (structural stall); SC-002 restated |
| 2026-11-14 | Gate 1 | continue (per the user's "run Bundle 1 remainder then Bundle 2") | Bundle 2 started |
| 2026-11-14 | Gate 2 | Fix spec, approve all (Recommended) | I1, I2 and A1 fixed in spec; G1 and C1 noted in T010; T001-T018 approved; path /speckit-implement |
| 2026-11-14 | implement (T011 blocker) | Design: "Fix + linear (Recommended)" | Zero-objective fallback (obj = h when u is all zero); schedule beta = f |
| 2026-11-14 | Gate 3 | Accept, merge to develop (Recommended) | Merged into local develop (81a62532b); no push or PR |
| 2026-11-14 | — | "Use speckit human loop": run Bundle 1 remainder then Bundle 2 to Gate 2 | Gate 1 treated as "continue" unless clarify raises blocking questions; commits deferred to one per bundle |


## Approved Implementation Scope
- Approved: yes (2026-11-14), path `/speckit-implement`
- Scope: all
- Tasks approved: T001-T018 (T018 commits only)
- Tasks deferred: none
- Files allowed: see implementation-review.md
- Files not allowed: see implementation-review.md

## Pointers
- Implementation receipt(s): specs/20261114-195926-greedy-orthogonal-directions/agent-runs/20261114T235258Z-greedy-orthogonal-directions/implementation-receipt.md
- Implementation review: specs/20261114-195926-greedy-orthogonal-directions/implementation-review.md

## Open Risks and Ambiguities
- Deviations (see receipt):
  - the zero-objective fallback;
  - `testGreedyExtremeRayBasisResume.m` was edited (bias off is pinned for the iDopaNeuroC comparison);
  - `testHook.biasSchedule` was kept and documented.
- Models above `maxElementsForSpectrum` run unbiased (follow-up).
- Closed. Push or PR only on explicit confirmation.
