# Quickstart: check the fix

From the repository root, on branch `20261211-155631-fix-three-ci-tests`, with `MATLAB_SAFE` set to
the memory-capping MATLAB launcher:

```bash
V=specs/20261211-155631-fix-three-ci-tests/verification

# the three tests, run by name as the CI runner runs them: expected all passed
"$MATLAB_SAFE" --mem 8G --timeout 3600 -batch \
  "initCobraToolbox(false); addpath('$V'); runByName({'testCheckThermodynamicConsistency', \
   'testGreedyExtremeRayBasis', 'testGreedyExtremeRayBasisResume'})"

# the name resolves to the real test first
"$MATLAB_SAFE" --mem 6G -batch \
  "initCobraToolbox(false); disp(which('testCheckThermodynamicConsistency', '-all'))"

# the defect registry still matches the test headers: expected exit 0
python3 .github/scripts/known_defects.py --check
```

The diff against the base must hold only the moved script and the two greedy tests, apart from this
feature's directory:

```bash
git diff --stat -M upstream/develop -- src test deprecated
```
