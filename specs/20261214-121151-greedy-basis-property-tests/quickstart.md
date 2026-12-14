# Quickstart: validating the feature

Prerequisites: COBRA Toolbox initialised (`initCobraToolbox(false)`), an LP solver (gurobi is what CI
uses), the `papers` submodule for the iDopaNeuroC section (it is skipped, with the reason printed,
without it).

1. Narrowest test first, run by name as CI runs it:

   ```matlab
   cd(fullfile(fileparts(which('initCobraToolbox')), 'test', 'verifiedTests', 'analysis', 'testTopology'))
   run('testGreedyExtremeRayBasisResume.m')   % expect: "... passed", iDopaNeuroC line reports 105 rays, valid
   run('testGreedyExtremeRayBasis.m')         % expect: passes; negative controls run silently
   run('testCheckNullspaceBasis.m')           % the oracle, unchanged, must still pass
   ```

2. No stored basis is loaded (SC-002):

   ```bash
   git grep -n "greedyBiasOffBaseline\|greedyReproductionReference\|greedyIDopaNeuroCLeftBaseline" -- test/
   # expect: no output
   ```

3. Validity does not depend on which valid basis is returned (SC-004): in a session, take the
   returned `Zpos` of each replaced section, permute its rays and multiply each by a random positive
   factor, and call `assertValidBasis` on it: it passes. Recorded in `verification/`.

4. Timing (SC-005): wall time of each test by name, compared with research R7.

5. Scope (SC-006): `git diff --stat develop` lists only the two tests, the three deleted `.mat`
   files and this feature's `specs/` folder. `python3 .github/scripts/known_defects.py --check`
   gives the same output as on `develop` (FR-013).

6. CI: push the branch in a PR to opencobra/cobratoolbox; both tests pass on the R2024b/gurobi 12
   runner (SC-001).
