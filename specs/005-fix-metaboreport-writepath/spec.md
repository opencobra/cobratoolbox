# Feature Specification: Repair the MetaboRePort tutorial write-path bug

**Feature Branch**: `005-fix-metaboreport-writepath`

**Created**: 2026-07-14

**Status**: Deferred — investigated, NOT implemented. The tutorial is multiply broken
(see [findings.md](./findings.md)); reviving it end-to-end is open-ended and out of
proportion to a "write-path repair". Problems recorded for a future feature.

**Input**: User description: "speckit MetaboRePort write-path repair"

## Clarifications

### Session 2026-07-14

- Q: Where does the fix land, and how? → A: In the **tutorials submodule**
  (opencobra/COBRA.tutorials): edit the tutorial, commit to the submodule, bump the
  submodule pointer in the main repo, and push the submodule commit upstream (the user
  is a COBRA maintainer). Chosen at the pre-spec scoping gate ("Submodule fix + pointer bump").
- Q: Does this make the tutorial fully runnable? → A: No. The write-path fix removes the
  "Permission denied" error only; the tutorial still needs input reconstruction data
  (which does not ship) to complete. Full completion / repurposing is OUT OF SCOPE.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The tutorial no longer errors on its own output folders (Priority: P1)

Anyone who runs the MetaboRePort tutorial gets past the folder-creation step without a
"Permission denied" error, because the tutorial writes its output under a writable
location instead of the filesystem root.

**Why this priority**: This is the whole feature — a one-line configuration bug makes the
tutorial unrunnable for every user on its very first `mkdir`.

**Independent Test**: Run the tutorial's path-setup section (the `mkdir` calls) headless
and confirm no "Permission denied" error and that the folders are created under a writable
directory.

**Acceptance Scenarios**:

1. **Given** the default (empty) `root`, **When** the tutorial's path-setup section runs,
   **Then** the output folders are created under a writable location (not `/`) and no
   "Permission denied" error occurs.
2. **Given** a user who sets `root` to their own writable path, **When** the tutorial runs,
   **Then** the output folders are created under that path (the user-configurable intent is
   preserved).
3. **Given** the fix is committed, **When** the submodule pointer is examined, **Then** the
   main repo references the updated tutorials-submodule commit containing the fix.

### Edge Cases

- **User explicitly sets `root`**: the fix must only supply a default when `root` is empty;
  a user-provided `root` must be honoured unchanged.
- **`.m` vs `.mlx` drift**: the runnable `.m` and the source `.mlx` live side by side; the
  fix must not leave them inconsistent (either update both or record the `.mlx` as a
  follow-up).
- **Later failure on missing data**: after the fix, the tutorial may still error further on
  (no input reconstructions ship) — that is expected and NOT part of this feature's DoD.
- **Upstream push**: pushing to opencobra/COBRA.tutorials is outward-facing and must be
  confirmed before it happens.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The tutorial MUST default its output base path to a writable location when the
  user-defined `root` is empty, so the folder-creation (`mkdir`) step targets a writable
  directory instead of the filesystem root.
- **FR-002**: A user-supplied non-empty `root` MUST be honoured unchanged (the fix only
  supplies a default; it does not override user configuration).
- **FR-003**: The change MUST be minimal — it fixes only the empty-`root` default and does not
  restructure the tutorial or change what it computes/reports.
- **FR-004**: The fix MUST be applied in the tutorials submodule (opencobra/COBRA.tutorials),
  committed there, and the submodule pointer in the main repository updated to reference it.
- **FR-005**: The runnable `.m` and its source `.mlx` MUST NOT be left inconsistent — either
  both are updated, or the `.mlx` update is recorded as an explicit follow-up.
- **FR-006**: No main-repo `src` function (including `generateMetaboReport`) and no scientific
  result or public interface may change.
- **FR-007**: The upstream push of the submodule commit MUST be treated as an outward-facing
  action and confirmed with the user before it is performed.

### Key Entities *(include if feature involves data)*

- **`root`**: the user-configurable output base path in the tutorial; empty by default, which
  is the bug. The fix gives it a writable default.
- **Submodule pointer**: the commit of opencobra/COBRA.tutorials referenced by the main repo;
  updated to include the fix.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Running the tutorial's path-setup section produces no "Permission denied" error
  and creates the output folders under a writable location.
- **SC-002**: A user-set `root` is used verbatim (verified by inspecting the guarded default).
- **SC-003**: The main repo's submodule pointer references a COBRA.tutorials commit that
  contains the fix.
- **SC-004**: No main-repo `src` file changes; the diff is confined to the one tutorial file
  (and the submodule pointer / spec artifacts).

## Assumptions

- The user (a COBRA maintainer) has push access to opencobra/COBRA.tutorials.
- A writable default such as `fullfile(tempdir, 'MetaboRePort')` is acceptable for the
  tutorial's outputs (exact default confirmed in planning).
- The tutorial's inability to complete without input data is a separate, out-of-scope concern.
