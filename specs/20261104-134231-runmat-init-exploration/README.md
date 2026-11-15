# RunMat initialisation exploration (findings inbox)

**Created**: 2026-11-04
**Status**: Exploration. This is not a feature spec; it is an inbox of findings for
Spec Kit features in this repository to pick up.

## Purpose

The RunMat repository (`../runmat`, branch `feature/clean-room-matlab-builtins`)
runs `initCobraToolbox` and then `testAll` under RunMat to find what blocks them. It
runs a **scratch copy** of this repository, never this checkout. To get past a stop,
the scratch copy may have lines of `initCobraToolbox.m` bypassed. Every bypass, and
every COBRA-side problem seen, is recorded in `findings.md` so that work here can
proceed in parallel. Candidate destinations are
`20261104-001324-runmat-init-mode` and `20261102-153951-runmat-compat`.

Nothing in this folder changes COBRA source. Any change goes through this
repository's own Spec Kit gate.

## Protocol

- One row per finding in `findings.md`, with an ID `X<n>`. IDs are never reused.
- **Owner** names the side expected to act:
  - **COBRA**: a fix or rewrite in this repository.
  - **RunMat**: a RunMat defect, numbered as in the RunMat defect report
    `specs/001-clean-room-matlab-builtins/upstream-defect-report-2026-11-03.md`.
  - **Spec**: missing clean-room specification, numbered `SD-<n>` as in the RunMat
    register `specs/001-clean-room-matlab-builtins/spec-debt.md`.
- **Scratch bypass** records exactly what was changed in the scratch copy to proceed.
  A bypass is not a recommended fix.
- A COBRA feature that takes a finding records its folder in **Picked up by**.

## Scratch setup (for reproduction)

- Scratch copy: a copy of this repository at commit `87573f1e8` (plus local edits
  noted per finding), driven by `initCobraToolbox(false)` with `COBRA_CI=1`.
- RunMat build: the release CLI from `../runmat` at the commit noted per finding.
