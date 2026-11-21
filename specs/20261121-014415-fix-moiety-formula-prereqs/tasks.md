# Tasks: Conserved moiety formulas on a model with real data

**Feature**: `20261121-014415-fix-moiety-formula-prereqs` | **Date**: 2026-11-21

**Input**: [spec.md](./spec.md), [plan.md](./plan.md), [research.md](./research.md), [quickstart.md](./quickstart.md)

## Format: `[ID] [P?] [Story] Description`

`[P]` marks a task that may run in parallel with other `[P]` tasks: different files, no shared
state, no ordering between them.

## Path Conventions

Source under `src/<domain>/`, tests under `test/verifiedTests/<category>/` mirroring the source
path, as the repository already does. Paths below are repository-root relative.

---

## Phase 1: Setup

No setup. The repository, its harness and its layout are in place; this feature adds no dependency
and no new directory beyond the test files' own.

---

## Phase 2: Foundational (Blocking Prerequisites)

- [ ] **T001** Confirm each defect reproduces on this branch before changing anything, by running
  the three snippets in [quickstart.md](./quickstart.md) "Reproduce the defects". Record the exact
  error text for each. This is what makes FR-007 and SC-005 checkable: a regression test that was
  never seen to fail proves nothing.
- [ ] **T002** [P] Verify MATLAB coding standards for the edits planned: no `evalc`, no built-in
  shadowing, warnings left visible, no swallowed `try`/`catch`, no `nargin` added, messages via
  `fprintf` in the format already used by neighbouring diagnostics.

---

## Phase 3: User Story 2 - The elemental matrix can be constructed at all (Priority: P1)

Taken first although it is Story 2 in the spec: Story 3 cannot be observed until this is fixed,
because the function that exposes it cannot run.

### Tests for User Story 2

- [ ] **T003** [P] [US2] Write `test/verifiedTests/analysis/testTopology/testConstructElementalMatrix.m`
  covering: a single known formula returns a matrix and element symbols (US2-1); supplying charges
  produces the documented electron column (US2-2); a list containing an unknown formula returns a
  zero row for it (US3-2). Confirm it fails now.

### Implementation for User Story 2

- [ ] **T004** [US2] Restore `src/analysis/topology/conservedMoieties/atomicNumbers.mat` from the
  parent of commit `008e0e4f5`, which is where it was deleted. Verify the restored blob is 741
  bytes with md5 `93caf19f1b54a5d24aa4f6d3f589ba99`, matching the copies in the older local
  toolboxes. Do not regenerate it.
- [ ] **T005** [US2] Re-run T003; the first two cases pass, the unknown-formula case still fails,
  which is Story 3.

**Checkpoint**: `constructElementalMatrix` runs on well-formed input.

---

## Phase 4: User Story 3 - A model with unknown formulas is accepted (Priority: P2)

### Tests for User Story 3

- [ ] **T006** [P] [US3] Write
  `test/verifiedTests/reconstruction/testModelGeneration/testNumAtomsOfElementInFormula.m`
  covering: an empty formula counts 0 for any element (US3-1); a whitespace-only formula counts 0;
  an ordinary formula is unchanged, so the fix is confined to the empty case. Confirm it fails now.

### Implementation for User Story 3

- [ ] **T007** [US3] In `src/reconstruction/modelGeneration/massBalance/numAtomsOfElementInFormula.m`,
  return 0 for an empty or whitespace-only formula before the reversed-convention check that
  indexes `formula(1)`. Leave every other path untouched.
- [ ] **T008** [US3] Re-run T006 and T003; all cases pass, including the unknown-formula case that
  T005 left failing.

**Checkpoint**: the elemental matrix can be built for a model with incomplete formulas — which is
every real model.

---

## Phase 5: User Story 1 - A malformed rxnfile is reported, not fatal (Priority: P1)

Independent of Phases 3 and 4; placed last only because it needs fixtures to write.

### Tests for User Story 1

- [ ] **T009** [P] [US1] Write
  `test/verifiedTests/dataIntegration/testChemoInformatics/testCheckRXNFiles.m`: build a small
  model and a scratch directory holding one well-formed rxnfile and one whose substrate and product
  atom elements disagree; assert the call returns rather than raising, that the offending reaction
  is flagged as not element-matching and the well-formed one is not (US1-1), and that a directory
  with several malformed files is handled in one call (US1-2). Clean the scratch directory up.
  Confirm it fails now with `Unrecognized function or variable 'RXNfileName'`.

### Implementation for User Story 1

- [ ] **T010** [US1] In `src/dataIntegration/chemoInformatics/RXN/checkRXNFiles.m`, repair the
  element-conservation message: name the reaction `rxn`, obtain the formula locally with
  `printRxnFormula` exactly as line 128 does, and index the returned cell. Do not touch the flag
  assignment above it, which is already correct.
- [ ] **T011** [US1] Re-run T009; all cases pass.

**Checkpoint**: all three defects fixed, each with a test that failed before it.

---

## Phase 6: Verification

- [ ] **T012** Run the full test suite and compare against the parent commit: no test that passed
  before may fail now (FR-006, SC-006).
- [ ] **T013** Carry out the end-to-end reproduction in [quickstart.md](./quickstart.md) on
  iDopaNeuroC: `constructElementalMatrix` then `estimateMoietyFormulas(model.L', E, elements)`
  returns one formula per moiety with no error (SC-004). Record the residual
  `max |L'M - E|` and the share of metabolites reproduced exactly — a property of that model's `L`,
  reported and not fixed here.
- [ ] **T014** Confirm `buildAtomTransitionMultigraph` completes in one run over a corpus with
  malformed rxnfiles (SC-001), using the layered iDopaNeuroC corpus that previously needed one run
  per bad file.

---

## Dependencies

- T001 before everything: the failures must be seen before they are fixed.
- T004 before T005; T007 before T008; T010 before T011.
- Phase 3 before Phase 4 (Story 3's symptom is only reachable once Story 2 is fixed).
- Phase 5 is independent of Phases 3 and 4 and may be done at any point after T001.
- T012, T013, T014 last.

## Parallel Opportunities

T002, T003, T006 and T009 touch different files and may be written in parallel. The three
implementation tasks T004, T007 and T010 also touch different files, but each is gated on its own
test being seen to fail first.
