/speckit-human-loop

Feature: change COBRA Toolbox source so that `initCobraToolbox` and then `test/testAll.m` run under both MATLAB and RunMat from the same code, without a RunMat-only branch, working through the findings that the RunMat exploration records.

## Context

- The RunMat repository (`../runmat`, branch `feature/clean-room-matlab-builtins`) runs a scratch copy of this repository under RunMat. It does not run this checkout.
- To get past each stop, it bypassed lines in the scratch copy and recorded every bypass and problem in `specs/20261104-134231-runmat-init-exploration/findings.md` (rows X1–X25, more to come). Read its `README.md` for the protocol and owner codes.
- With those bypasses, `initCobraToolbox(false)` with `COBRA_CI=1` now runs to completion under RunMat (X25). The bypasses are not fixes. Several of them change behaviour, and none has been checked in MATLAB.
- Two earlier features in this repository bear on this one, and the spec must say how it relates to each:
  - `20261102-153951-runmat-compat`: a bounded mechanical slice. Its FR-008 says "explicit calls only, no RunMat-specific fallbacks", and it excludes `external/`.
  - `20261104-001324-runmat-init-mode`: an opt-in `initCobraToolbox(updateToolbox, 'runmat')` mode, with a debt register.
- This feature aims at code that needs no mode switch: the same lines must give the same results in MATLAB as before, and must also run under RunMat. Where that is impossible, the finding stays with RunMat or the spec repository and is not worked around here.

## Required behaviour

1. **Triage every finding.** Triage X1–X25, and any row added later, into exactly one class:
   - **(a) COBRA defect.** The code is wrong or fragile in MATLAB too. Examples to check: X1 (`docs/source/notes` does not exist), X23 (unsuppressed call at `initCobraToolbox.m:819`), X8 (a loop bound taken from `length` of a possibly empty result).
   - **(b) Portable rewrite.** An equivalent form gives identical results in MATLAB and avoids a construct RunMat does not yet support. Candidates: X11 (two-subscript growth of `solverStatus`), X21 (shape after a logical mask), and X9, X23 and X24 (`setdiff` and `unique` on cellstr).
   - **(c) Leave to RunMat or to the spec.** The construct is ordinary MATLAB, a fix is already on the RunMat side, or a rewrite would touch too many files. Examples: X6 (`deal` and `which`, which RunMat is now implementing from imported specs), X2–X5, X7, X10, X12, X14, X17, X18 and the parts of X20 marked fixed, and X22 (`strjoin` on cellstr, used by about 100 files and logged as SD-17).
   - Record the class and its reason in the spec. Fill in the **Picked up by** column of `findings.md` for each row taken.
2. **Identical MATLAB behaviour.** Every class (a) or (b) change must leave MATLAB behaviour identical: the same outputs, order, orientation, class and printed output. A replacement for a sorting set operation must sort exactly as before.
   - The scratch bypasses `x(~ismember(x, y))` (X9, X24) and the commented-out `unique` (X23) keep the original order or keep duplicates, so they are **not** acceptable as they stand.
   - Show equivalence with a MATLAB test for each changed call site, on the inputs that site actually sees.
3. **No RunMat-only branches.** Do not test for the runtime (no `isRunMat`, version or `exist` probes used to pick a code path). If the human prefers keeping the `'runmat'` mode of `20261104-001324` for some items, record that as a decision at the gate.
4. **Behaviour changes need a gate decision.** Ask the human about:
   - X16: `savepath` writes to `~/.config/runmat` under RunMat. Should it be skipped when `COBRA_CI` is set?
   - X1: remove the line, or guard it with `isfolder`?
5. **Investigate X13.** Under RunMat no solver passes the validation solve in `changeCobraSolver(..., 0, 1)`, so `testAll` would treat every solver as unavailable. Find the first statement where the run diverges, starting with glpk and pdco. Classify the cause as (a), (b) or (c). Do not hide it: a solver must not be marked working unless it is.
6. **`external/` stays out of scope**, as in `20261102-153951` (X19 and X20 are in `external/base/utilities/rdir/rdir.m`). Record any `external/` item as a follow-up and do not edit it.
7. **Keep going into `testAll`.** After init, run `testAll` under RunMat. Every new stop becomes a `findings.md` row first (classified as above), then a change only for class (a) or (b).

## Acceptance

- **MATLAB.** `initCobraToolbox` and `testAll` give results no worse than this repository's latest MATLAB baseline. Identify the baseline used: the MATLAB `testAll` comparison in `b13ba67e7` and the receipts under `specs/20261102-153951-runmat-compat/`. Every changed call site has a MATLAB test of equivalence.
- **RunMat.** `initCobraToolbox(false)` with `COBRA_CI=1` completes with none of the scratch bypasses for rows classed (a) or (b) applied. Report which class (c) rows still need a bypass, with the RunMat commit used.
  - Build the RunMat release CLI from `../runmat` (see `findings.md` for the commit; build and run instructions are in the RunMat session's notes, and the binary needs the HDF5 library on `LD_LIBRARY_PATH` for that process only).
- **testAll counts.** Report test counts under both runtimes with their scope: how many tests were run, passed, failed and not runnable, and why.

## Constraints and non-goals

- **Clean room.** MATLAB may be run here to verify COBRA, but no MATLAB output, documentation text or observation from this work may be sent to the `../runmat` repository. Report RunMat-side problems only as `findings.md` rows that describe RunMat's behaviour, leaving specifications to the `matlab-interface-spec` repository.
- **Separate worktrees.** Do not edit the RunMat repository or the RunMat scratch tree from this feature.
- **Uncommitted edits.** At the time of writing, this checkout has unrelated uncommitted edits to `findSExRxnInd.m` and `findStoichConsistentSubset.m`. Leave them alone, and do not commit them as part of this feature.
- **Out of scope; record each as a follow-up:** `external/`, the `strjoin` sweep (SD-17), and changes to solver interfaces or MEX files.
