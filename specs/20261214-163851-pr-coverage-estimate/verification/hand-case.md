# A case worked by hand (SC-003)

One file, `src/a.m`. `-` not executable, `0` executable and not run, `1` run.

| Baseline (full run) | mark | Pull request (selected tests) | mark | Matches baseline line |
|---|---|---|---|---|
| `f` | - | `f` | - | 1 |
| `a` | 1 | `a` | 0 | 2 |
| `b` | 1 | `B` (modified) | 1 | none |
|     |   | `n1` (added) | 0 | none |
|     |   | `n2` (added) | 1 | none |
| `end` | - | `end` | - | 4 |

By hand:

- **Before** (the target branch, from the baseline): executable `a`, `b` = 2; covered 2.
- **After**: executable `a`, `B`, `n1`, `n2` = 4. `a` did not change and was covered in the
  baseline: covered. `B` was run: covered. `n1` was not run. `n2` was run. Covered 3.
- **Added** executable lines: `B`, `n1`, `n2` = 3, of which tested 2. **Removed**: the old `b`,
  1, which was covered.
- **Patch coverage**: 2 of 3. Untested changed lines: 1, in `src/a.m`.
- Estimated project coverage: 2/2 = 100 % → 3/4 = 75 %.

The script (`test_added_and_modified_lines_count_only_from_the_run` in
`.github/scripts/test_coverage_summary.py`): before 2 of 2, after 3 of 4, added 3 with 2 tested,
removed 1 with 1 covered, patch 2 of 3, untested `{"src/a.m": 1}`. Equal.

The other rules have one hand-worked test each in the class `LineRules` of that file, with the
reasoning in the test's comments.
