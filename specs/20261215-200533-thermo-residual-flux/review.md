# Review: residual fluxes and thermodynamic consistency

**Date**: 2026-12-15. **Base**: `upstream/develop` at `25990cea6`.

- **Change**: `findThermoConsistentFluxSubset`, the identification of the nonzero fluxes: the repaired
  flux and the unrepaired flux are compared with `param.epsilon` instead of 0 (4 code lines, and
  the comment). No interface, option or output field changes.
- **Test**: a new section of `testCheckModelProperties.m`: the hand-built loop model, three random
  states. Before the fix it fails at the loop assertion (`verification/test-first.txt`); after, the
  test passes by name (`verification/test-final.txt`).
- **Loop model, seeds 1 to 5**: before, every reaction thermodynamically flux consistent; after,
  EX_A, EX_D and R1 only, R1 forward only, metabolites A and D only. The same for every seed.
- **ecoli_core**: seed 0 gives the same counts before and after (87 flux consistent, 66
  thermodynamically flux consistent, 38 forward, 12 reverse).
- **The two known defects of this stage are unchanged**: seeds 2 and 5 still stop with the
  assignment error, now at line 646 (five comment lines were added above it; the test header and
  the registry say 646); the counts still vary between seeds (66 and 67 for seeds 1 and 3).
- **Decisions**: fixed in `findThermoConsistentFluxSubset`, as tested in the maintainer's handover;
  `optCardThermo` still returns the repaired flux with its residue, and `thermoKernel`, its other
  caller, is unchanged (follow-up). The test is in `testCheckModelProperties.m` because
  `findThermoConsistentFluxSubset` is still blocked in the back-fill ledger and has no test file of
  its own.
- **`checkcode`**: 12 and 5 messages, as before the change.
- **Not verified here**: the Recon3D figures (the handover's: 8,836 to 8,748 thermodynamically flux
  consistent reactions); the ReconXKG networks; `tutorial_findThermoConsistentFluxSubset`, which
  stops at a script missing from the repository before it reaches the function; line coverage; the
  test after the comment-only edit of its header; CI.
