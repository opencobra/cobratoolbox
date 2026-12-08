# Implementation Plan: Conserved moiety formulas on a model with real data

**Branch**: `20261121-014415-fix-moiety-formula-prereqs` | **Date**: 2026-11-21 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/20261121-014415-fix-moiety-formula-prereqs/spec.md`

## Summary

Three failure paths in existing functions each raise an error where they should report and carry
on, and between them they make conserved moiety formulas uncomputable on any real model. The work
is two small edits, one restored data file, and three regression tests that fail on the parent
commit. No interface changes, no new dependency, no behaviour change on well-formed input.

The three are independent of each other and could land in any order, but they are one feature
because they sit on one path: a modeller asking for moiety formulas meets all three in turn, and
fixing any two still leaves nothing computable.

## Technical Context

**Language/Version**: MATLAB (R2026a locally; no language feature newer than the repository's
existing floor is introduced)

**Primary Dependencies**: none added. `printRxnFormula`, already used in the same loop, and the
repository's own `atomicNumbers.mat`.

**Storage**: one tracked binary data file, 741 bytes, restored to its original path.

**Testing**: `test/verifiedTests/`, through the repository's existing harness.

**Target Platform**: any platform the toolbox supports; nothing here is platform-specific.

**Project Type**: scientific function library.

**Performance Goals**: not a performance feature. One incidental effect: building an atom
transition multigraph over a corpus containing *k* malformed rxnfiles currently needs *k+1* runs to
discover them one at a time and never completes; afterwards it needs one. On the iDopaNeuroC
corpus *k* is at least 50.

**Constraints**: behaviour on well-formed input must be unchanged, and the element-matching flag
that the faulty branch sets must keep its current value.

**Scale/Scope**: two source files edited, one data file restored, three test files added.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- **Scientific code quality**: touches the chemoinformatics rxnfile reader and the mass-balance
  formula parser, and restores data the conserved-moiety elemental matrix builder loads. No
  formulation, solver or numerical boundary is crossed: every edit is on a diagnostic or failure
  path. The scientific contract — which rxnfiles are accepted, what the elemental matrix holds for
  a known formula — is unchanged.
- **Testing and reproducibility**: three narrow tests, one per defect, each failing on the parent
  commit (FR-007, SC-005). Fixtures: two small rxnfiles written by the test itself, one well formed
  and one violating elemental conservation; a short formula list including an empty string. The
  end-to-end check (SC-004) needs iDopaNeuroC, which is not in this repository, so it is recorded
  in quickstart.md as a manual reproduction rather than as a test.
- **User experience and diagnostics**: the point of the feature. A malformed rxnfile becomes a
  named message and a recorded flag instead of an aborted run. The message follows the wording and
  format of the neighbouring diagnostics in the same loop, so output stays uniform. No new print
  levels, nothing silenced.
- **Performance and numerical integrity**: no numerical path changes. Nothing is made skippable for
  speed and no diagnostic is removed; the incidental gain above comes from not aborting, not from
  doing less work.
- **External-solver configuration audit**: N/A — no external solver is invoked.
- **Spec-driven scope control**: edit exactly
  `src/dataIntegration/chemoInformatics/RXN/checkRXNFiles.m` and
  `src/reconstruction/modelGeneration/massBalance/numAtomsOfElementInFormula.m`; restore
  `src/analysis/topology/conservedMoieties/atomicNumbers.mat`; add three test files. Read-only:
  everything else, in particular `estimateMoietyFormulas.m`, `constructElementalMatrix.m` and
  `buildAtomTransitionMultigraph.m`, which are correct and merely blocked. No new dependency, no
  new abstraction. `external/`, `deprecated/`, `old/` and submodules untouched.
- **MATLAB coding standards**: no `evalc`, no shadowing of built-ins, warnings stay visible, no new
  `try`/`catch` and none swallowed, no `nargin` added. The repaired message uses `fprintf` with the
  same format as its neighbours.
- **Parameter-setting fidelity**: N/A — nothing is ported or rendered into another language or a
  literate document.
- **Alternative-runtime debt**: N/A — no code path here exists only for a non-MATLAB runtime, and
  nothing non-MATLAB is requested as a runtime builtin.
- **Artifact placement**: `atomicNumbers.mat` returns to
  `src/analysis/topology/conservedMoieties/`, the path its loader names and the one it held until
  commit `008e0e4f5`. It is reference data read by a source function, not generated output, so
  `src/` is right and `data/` is not. `.gitattributes` already marks `*.mat` as binary, the
  repository does not use Git LFS for it, and no `.gitignore` rule covers this path, so it is
  tracked exactly as before with no new carve-out. Test fixtures are written by the tests into
  their own directories and cleaned up. No other file moves.

**Gate result**: pass. No violations, so Complexity Tracking is empty.

## Project Structure

### Documentation (this feature)

```
specs/20261121-014415-fix-moiety-formula-prereqs/
├── spec.md
├── plan.md
├── research.md
├── quickstart.md
└── checklists/
    └── requirements.md
```

No `data-model.md` and no `contracts/`: the feature introduces no entity and changes no interface.

### Source Code (repository root)

```
src/
├── dataIntegration/chemoInformatics/RXN/checkRXNFiles.m          # edit: report, do not throw
├── analysis/topology/conservedMoieties/
│   ├── atomicNumbers.mat                                         # restore: deleted in 008e0e4f5
│   └── constructElementalMatrix.m                                # read-only: its loader is correct
└── reconstruction/modelGeneration/massBalance/
    └── numAtomsOfElementInFormula.m                              # edit: empty formula counts 0

test/verifiedTests/
├── dataIntegration/testChemoInformatics/testCheckRXNFiles.m      # new
├── analysis/testTopology/testConstructElementalMatrix.m          # new
└── reconstruction/testModelGeneration/testNumAtomsOfElementInFormula.m   # new
```

**Structure Decision**: the existing layout is used unchanged. Each edit stays in the module owning
the function, and each test goes under the `test/verifiedTests/` category mirroring its source
path, as the repository already does.

## Complexity Tracking

No constitutional violations, so no entries.

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|--------------------------------------|
| — | — | — |
