# Tasks: MetaboRePort write-path repair

**Input**: spec.md, plan.md. **Tests**: bounded `matlab -batch` of the path-setup section.

## Phase 1: Fix (US1)

- [ ] T001 [US1] Edit `tutorials/reconstruction/metaboRePort/tutorial_MetaboRePort.m` (submodule): after `root = '';`, add a guard `if isempty(root); root = fullfile(tempdir, 'MetaboRePort'); end`. Honour a user-set non-empty `root` unchanged.
- [ ] T002 [US1] Handle the co-located `.mlx`: attempt to keep it in sync with the fixed `.m` (re-export via MATLAB if feasible); if not, record the `.mlx` sync as an explicit follow-up (FR-005) so `.m`/`.mlx` do not drift.

## Phase 2: Verify

- [ ] T003 Run the tutorial's path-setup section (lines ~1–28) headless via `timeout`-bounded `matlab -batch` with the fix; confirm no "Permission denied" and that the output folders are created under `tempdir/MetaboRePort` (SC-001). Note any later error is expected (missing data) and not a regression.

## Phase 3: Submodule integration & polish

- [ ] T004 Commit the fix in the submodule (COBRA.tutorials) with an openCOBRA-style message; stage the updated submodule pointer in the main repo (SC-003).
- [ ] T005 Push the submodule commit to opencobra/COBRA.tutorials — ONLY after Gate 3 confirmation (outward-facing; FR-007).
- [ ] T006 Write the implementation receipt under `agent-runs/`; point human-loop.md at it; record the `.mlx` follow-up if not synced.

## Accounted-for outcomes
- Fixes the empty-`root` write-path bug (Permission denied) in the canonical tutorial.
- Out of scope (documented): full tutorial completion (needs input data), repurposing MetaboRePort as a test.
