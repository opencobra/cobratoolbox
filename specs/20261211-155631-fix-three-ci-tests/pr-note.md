Fix the three tests still failing after #2738

## Summary

This PR fixes the three CI failures of #2738 that #2739 doesn't fix. No toolbox function changes:

- `testCheckThermodynamicConsistency` failed because CI ran a stale script of the same name instead of the test. The script moves, unchanged, to `deprecated/`.
- `testGreedyExtremeRayBasis` and `testGreedyExtremeRayBasisResume` compared floating-point bases bit for bit with references recorded on another machine. The bases are the same up to rounding (at most 1.4e-15). They are now compared up to rounding, and the integer counts stay exact.

## `testCheckThermodynamicConsistency`: CI ran the wrong file

**Defect**: the CI runner (`test/runTestSuite_Actions.m`) runs each test by file name, `runScriptFile([file ext])`, so MATLAB runs the first file of that name on the path. A 14-line scratch script from 2025, `src/analysis/thermo/thermoFBA/testCheckThermodynamicConsistency.m`, has the same name as the test added on 2026-11-25. `initCobraToolbox` re-adds `src/analysis/thermo/**` near its end (to drop the `new` folders), so that script comes before `test/`. It builds a model without `sense` and calls the quarantined `checkThermodynamicConsistency`, which stops with "Incorrect size(model.sense)".

**Impact**: this test has failed on every CI run since 2026-11-25. The real test never ran in CI.

- **Before**: `which('testCheckThermodynamicConsistency', '-all')` lists the `src/` script first.
- **After**: the script moves, unchanged (a 100% rename), to `deprecated/_additionalTests/testThermo/`, next to the other retired thermo tests. `deprecated/` sits below `test/` on the path, so the test runs; a user script that calls the old file by name still finds it.

## The greedy tests: exact comparison of floating-point bases

**Defect**: these tests and their reference `.mat` files came in with #2738. They compare the basis the function returns now with a basis stored from an earlier version, using `isequal`. The references were recorded on MATLAB R2026a with gurobi 13.0.3. On R2025a with gurobi 11.0.3, the function returns the same basis up to rounding:

| Run | Rays | LP solves | Rows, supports | Largest difference |
|---|---|---|---|---|
| ecoli, P | 11 = 11 | 11 = 11 | same | 4.2e-17 |
| ecoli, D | 11 = 11 | 61 = 61 | same | 0 |
| iDopaNeuroC `Zpos` | 105 = 105 | — | same | 1.4e-15 |
| iDopaNeuroC `Z` | — | — | same | 0 |

**Impact**: both tests fail on every machine except the one that recorded the references, including the CI runner.

- **Before**: `isequal(Zpos, expected.Zpos)` (and `isequal(ZposD, reference.Zpos) && isequal(ZD, reference.Z)`).
- **After**: `sameBasisUpToRounding(Zpos, expected.Zpos)`, a local function in each test:

```matlab
function same = sameBasisUpToRounding(A, B)
same = isequal(size(A), size(B));
if same
    tol = 1e-12 * max(1, full(max(abs(B(:)))));
    same = isequal(abs(A) > tol, abs(B) > tol) && full(max(abs(A(:) - B(:)))) <= tol;
end
end
```

- **The tolerance**: 1e-12 times the largest reference entry. That is about 700 times the largest difference measured, and about 1.7e7 times smaller than the smallest entry of a reference ray (1.68e-5). Another vertex changes entries at the scale of the rays, so it still fails.
- **The support**: only entries above the tolerance count, because the iDopaNeuroC `Z` holds 954 entries of rounding size (down to 9.3e-33).
- **What stays exact**: the integer counts (rays found, LP solves, restarts, targeted objectives, rays rejected for dependence), and the same-session comparisons the Resume header explains (copied vectors).
- **New negative controls**: a copy of the reference with one entry changed beyond the tolerance, one entry removed from the support, one entry added to it, or one column fewer must fail the comparison.
- The failure messages are unchanged; the comments now say "up to rounding", with the measurements.

Ronan, these are your tests: if you'd rather keep a bit-for-bit check in your own environment, say so.

## Tests (R2025a, gurobi 11.0.3)

- **Before**, on `develop`: the two greedy tests fail with the CI messages; `which -all` lists the `src/` script first, and that script stops with "Incorrect size(model.sense)", the CI message.
- **After**, run by name as CI runs them (`cd test; runScriptFile([name '.m'])`): the three tests pass. The reproduction section and the iDopaNeuroC comparison both ran ("iDopaNeuroC basis equal to the code before the options, up to rounding (105 rays)"), with their negative controls.

- `python3 .github/scripts/known_defects.py --check` gives the same output on this branch as on `develop`: it reports only the three test headers that #2739 fixes. With #2739 applied, it passes (1037 defects), and this change applies on top of #2739 without conflict.
- Coverage of `greedyExtremeRayBasis` is unchanged: the tests make the same calls with the same arguments; only the comparisons of the returned values change.

Details: `specs/20261211-155631-fix-three-ci-tests/` (`research.md` for the measurements, `review.md`).

🤖 Generated with [Claude Code](https://claude.com/claude-code)

---

## Replacement for #2739, "Not fixed here"

To paste into the description of #2739, in place of its "Not fixed here (3 failures, not from the merge)" section:

> ## Not fixed here (3 failures, not from the hand resolution)
>
> These three are fixed in #NNNN, a separate PR:
>
> - **`testGreedyExtremeRayBasis` and `testGreedyExtremeRayBasisResume`**: the tests and their references came in with #2738, from the fork side; the hand resolution didn't touch them. They compare floating-point bases bit for bit with references recorded on R2026a with gurobi 13.0.3. Elsewhere the bases are the same up to rounding (at most 1.4e-15), so the tests fail on the CI runner and on other machines.
> - **`testCheckThermodynamicConsistency`** ("Incorrect size(model.sense)") has failed since 2026-11-25. CI runs tests by file name, and a stale script of the same name in `src/analysis/thermo/thermoFBA/` comes first on the path, so CI ran that script instead of the test.
