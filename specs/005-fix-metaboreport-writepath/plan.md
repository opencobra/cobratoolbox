# Implementation Plan: MetaboRePort write-path repair

**Branch**: `005-fix-metaboreport-writepath` | **Date**: 2026-07-14 | **Spec**: [spec.md](./spec.md)

## Summary

Fix a one-line configuration bug in the MetaboRePort tutorial (in the tutorials submodule):
when the user-defined `root` is empty it must default to a writable location, so the tutorial's
`mkdir` calls no longer target the filesystem root and fail with "Permission denied". Commit to
the submodule, bump the pointer here, push upstream (confirmed at Gate 3). No src change; full
tutorial completion is out of scope.

## Technical Context

**Language/Version**: MATLAB (tutorial live-script + exported .m).
**Primary Dependencies**: none new; the fix is a guarded default assignment.
**Testing**: run the tutorial's path-setup section headless via a bounded `matlab -batch`;
confirm no "Permission denied" and folders created under a writable dir. (MCP session has been
hanging on heavy ops — use `timeout`-bounded `-batch`.)
**Target Platform**: any (the bug affects every platform where `/` is not writable).
**Constraints**: minimal one-file change; user-set `root` honoured; `.m`/`.mlx` kept in sync;
no `src` change; upstream push confirmed before it happens.
**Scale/Scope**: one tutorial file in the submodule + submodule pointer + spec artifacts.

## Constitution Check

- **Scientific code quality**: no model/solver/interface change; only a path default.
- **Testing/reproducibility**: verify via bounded `-batch` that the mkdir step no longer errors.
- **UX/diagnostics**: preserves the user-configurable `root`; writes under a writable default.
- **Performance/numerical integrity**: N/A.
- **External-solver config audit**: N/A.
- **Spec-driven scope control**: EDIT `tutorials/reconstruction/metaboRePort/tutorial_MetaboRePort.m`
  (and its `.mlx`) in the submodule; bump the submodule pointer. Read-only: all `src/`, incl.
  `generateMetaboReport`.
- **MATLAB standards**: keep the guard simple and readable; no evalc/nargin tricks.
- **Artifact placement**: change confined to the tutorial file; no generated artifacts committed.

## The change

```matlab
% Set root directory (user-defined base path for the tutorial's outputs)
root = '';
if isempty(root)
    root = fullfile(tempdir, 'MetaboRePort');   % writable default; was '' -> wrote to /
end
```

## Submodule mechanics

1. Edit the tutorial `.m` in `tutorials/` (the submodule working tree).
2. Sync the `.mlx`: attempt to re-export the fixed `.m` to `.mlx` via MATLAB; if not cleanly
   feasible, apply the same one-line edit is not possible in binary .mlx — instead record the
   `.mlx` update as a follow-up in the receipt (FR-005) so the two do not silently drift.
3. Commit in the submodule (COBRA.tutorials) with an openCOBRA-style message.
4. Update the submodule pointer in the main repo (stage the changed `tutorials` gitlink).
5. Push the submodule commit to opencobra/COBRA.tutorials — **only after Gate 3 confirmation**
   (outward-facing).

## Complexity Tracking

| Deviation | Why | Simpler alternative rejected because |
|---|---|---|
| Editing an upstream submodule + pushing to it | The buggy file lives only in COBRA.tutorials; the user chose the proper upstream fix | A main-repo-only change can't fix the canonical tutorial; editing only the derived copy would not fix what users run. |
