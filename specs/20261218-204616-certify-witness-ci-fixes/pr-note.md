## Fixes for the two CI failures (testCertifyFluxSigns, testCycleFreeFlux)

CI reported 2 failed tests out of 1,271. The job log is not public, so both were reproduced
locally on the merge commit CI ran, with gurobi 11.0.3.

### 1. `certifyFluxSigns`: a correction that overshoots a bound by less than `certTol` undoes the certificate

**What was wrong.** `certifyFluxSigns` corrects the flux so that it meets the rows exactly. If
the correction would move an entry outside its bounds by more than `certTol`, the entry is
held and the correction repeated. An entry moved outside by *less* than `certTol` was accepted
and then clipped to its bound. Clipping it moves the entry back, so the rows it is in are no
longer balanced: the residual is the overshoot times the entry's coefficients, which can be
above `certTol`. The function then treats those rows as rows it cannot satisfy and sets every
entry in them to zero. On e_coli_core this zeroed 35 reactions, including ATPS4r (135) and
GLNS (167); residuals of 60 followed, and the next passes zeroed the rest.

**Impact.** An exactly feasible flux is reported with every reaction undecided. In the test, the
barrier-without-crossover flux of seed 3 balances to 3.6e-9, and a plain least-norm correction
balances it to 7.5e-14, but the function returned an infeasible witness and 85 undecided
reactions. Over 20 seeds x 4 gurobi thread settings, this happened in 16 of 80 runs. Which runs
fail depends on the solver's barrier output, which is why the test can pass on one machine and
fail on CI.

**Before:**

```matlab
outside = free & (wNew < lb - certTol | wNew > ub + certTol);
```

**After:**

```matlab
% an entry moved outside its bounds by any amount is held, not clipped: clipping it would
% leave a residual of up to certTol times its coefficients, which the rows then fail
outside = free & (wNew < lb | wNew > ub);
```

Nothing else in the certificate changes: a certified entry still needs a witness that meets
every row and bound to `certTol`. After the fix: 0 infeasible witnesses in the same 80 runs;
for seed 3 the witness balances to 8.2e-14, and only entries with |v| <= 7.9e-9 are undecided.

### 2. `certifyFluxSigns`: a model without rows returns "zero" for nonzero fluxes

**What was wrong.** The column scale used in the last certification condition is the largest
|coefficient| of each column, taken over the rows. With no rows it is empty, so the condition
is empty, and neither the certified nor the undecided class is assigned: each entry keeps the
initial class 0.

**Impact.** For a model with no constraint rows, the nonzero fluxes 1 and -1 were classified as
zero (class 0). This was found by the case added for the coverage of the empty-matrix branch.

**Before:**

```matlab
colScale = full(max(abs(A), [], 1))';
```

**After:**

```matlab
colScale = ones(n, 1);   % a model without rows: max over no rows would be empty
if size(A, 1) > 0
    colScale = full(max(abs(A), [], 1))';
end
```

### 3. `testCycleFreeFlux`: the regularised flux was checked with no margin

**What was wrong.** Section (c) runs `cycleFreeFlux` with `exactZero = false` and checks that
the result meets `S*v = b` and the bounds to `feasTol` (1e-6). That result comes from the
regularised problem, where `S*v = b` is a constraint the solver meets to its own feasibility
tolerance, which the toolbox also sets to `feasTol`, and on its own scaled problem. So the
residual can reach `feasTol` or slightly exceed it: locally it is 0.95 `feasTol` with gurobi and
0.79 `feasTol` with pdco, and on CI it was above. `cycleFreeFlux` is not at fault; this path is
the behaviour from before this pull request.

**Impact.** The test fails depending on the solver version and machine.

**Fix (test only).** A flux that comes from the regularised problem is checked to
`regularisedTol = 10*feasTol` (10 is the factor of `cycleFreeFlux`'s default `eta`). This is
used in section (c), and in section (i) for the pdco result when the exact-zero LP is not
applied. Results of the exact-zero LP, which `cycleFreeFlux` checks to `feasTol` before
returning them, are still checked to `feasTol`.

### Sections that never ran on CI

Each test stops at its first failed assertion, so the later sections of both tests had not run
on CI. Every assertion that compares a solver-dependent value with a tolerance was measured
over 20 seeds x gurobi Threads {1, 2, 4, default}; after the fixes, each worst value is within
half its tolerance. The exception is `norm(S*w, inf) <= certTol` (0.94 `certTol`), which is the
function's own feasibility test and cannot fail once `witnessFeasible` holds.

### Tests added to `testCertifyFluxSigns`

- A solver-free regression case for defect 1: a correction that overshoots a bound by 5.3e-10.
  It fails on the previous function (all three entries undecided) and passes now.
- A model without rows (defect 2), the `lsqminnorm` fallback, senses and a coupling row without
  `d`/`dsense`, every entry forced by its bounds, `printLevel`, and the sense-length error.
- Line coverage of `certifyFluxSigns`: 174 of 175 lines. The exception is the `break` after a
  non-finite solve, which cannot be reached for finite data (the matrix solved is
  `AF*AF' + mu*I` with `mu > 0`), and is listed in the test header.

### Open issue, not changed here

The drop step sets *every* entry of a row it cannot satisfy to zero, whatever its size. With
defect 1 fixed this no longer happens for residuals caused by clipping. A row that truly cannot
be satisfied can still remove large fluxes, though, and with them the certificate of the whole
vector. Restricting the drop to entries of noise size would change the documented behaviour
(the hand-built case where every entry is at its upper bound ends as the zero flux), so it is
left to the function's author.

### Verification (local, gurobi 11.0.3)

- `testCertifyFluxSigns`, `testCycleFreeFlux`, `testCheckModelProperties`: pass, run by name as
  CI runs them. `testCertifyFluxSigns` failed at line 130 before the fix.
- `known_defects.py --check`: up to date. `checkcode`: no new messages.
- Records: `specs/20261218-204616-certify-witness-ci-fixes/`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
