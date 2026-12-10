# Research: Restore the code a merge dropped

## R1: Is the dropped code a merge error, or an intended change?

- **Decision**: a merge error.
- **Rationale**: in each case, one side changed the code and the other did not:
  - `findRxnIDs`: the fork side only added `end`;
  - `physiologicalConstraintsHMDBbased`: the fork side only added row separators, `catch` lines
    and the terminator;
  - `listBiGGModels` and `changeGeneAssociation`: the opencobra side never touched the
    terminators.

  A three-way merge keeps a change made on one side only. The hand resolution instead dropped one
  side, and the merge message says nothing of a deliberate removal. The CI report of #2738 shows
  the consequence: 40 new failures, against 1 before the merge.
- **Alternatives considered**: reverting `8ff6ab99f`. Rejected, because it would also undo the
  fork's work that #2738 delivered.

## R2: Which version is restored for `findRxnIDs.m`?

- **Decision**: the blob at `0980528a4`.
- **Rationale**: the fork side's only change from the base (`6de698345`) is the terminator, which
  that blob already has.
- **Alternatives considered**: re-applying the second half by hand. Rejected: it gives the same
  bytes, with more risk.

## R3: The registry generator rejects three headers

- **Decision**: add "None found." to the three headers.
- **Rationale**:
  - the generator stops on any header without the section;
  - the BiGG feature (20261201-132830) recorded no defect for its two tests;
  - `testCheckModelPropertiesSkip` tests one path of `checkModelProperties`, whose defects are
    recorded in `testCheckModelProperties.m`.

  These gaps predate the merge, one on each side. Without them filled, the registry cannot be
  regenerated, and the merged registry is stale: it has 906 entries, against 1037 when generated.
- **Alternatives considered**: leaving the registry stale. Rejected: it lists defects that #2737
  fixed, and Principle X requires it to be generated.

## R4: The three failures that are not from the merge

- **`testGreedyExtremeRayBasis` and `testGreedyExtremeRayBasisResume`**:
  - they compare gurobi output bit for bit with references recorded on the fork maintainer's
    machine;
  - neither the function nor the tests received anything from the opencobra side in this merge;
  - they are reported in the pull request, for the fork maintainer.
- **`testCheckThermodynamicConsistency`**: it has failed on every CI run since 2026-11-25, before
  any of these merges. It is reported, not changed.
