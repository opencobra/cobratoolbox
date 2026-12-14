# Quickstart: check the restore

From the repository root, on branch `20261210-163718-restore-merge-drops`, with `MATLAB_SAFE` set
to the memory-capping MATLAB launcher:

```bash
R=specs/20261208-133922-blocker-batch-a/verification/run_tests.sh
V=specs/20261210-163718-restore-merge-drops/verification

# the 38 tests that failed in the CI report of #2738: expected all passed
$R $V/failed-38.txt $V/test-final.log

# the tests of the other touched files: expected passed (or skipped for a declared requirement)
$R $V/touched-files-tests.txt $V/touched-final.log

# the defect registry matches the test headers: expected exit 0
python3 .github/scripts/known_defects.py --check
```

The diff against the base must touch only the four source files, the three test headers, the
registry and this feature's directory:

```bash
git diff --stat upstream/develop -- src test
```
