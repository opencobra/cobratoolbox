# Implementation receipt — 20261211-155631-fix-three-ci-tests

## Prompt

Maintainer, 2026-12-11, after checking that the three remaining failures of #2738 also fail on
their machine: "Could you fix these three failed tests?". The Spec Kit phases specify, plan, tasks,
analyze and implement were run in this session on that instruction, on a new branch from
`upstream/develop`.

## Final response

The three tests are fixed on their own branch and PR. Spec Kit ran from start to finish, and all
three tests pass on the maintainer's machine when run by name, the way CI runs them. The response
gives the branch, the prefilled pull request link, what each fix does, the verification, and the
replacement text for the "Not fixed here" section of #2739.

## Diff summary

- `src/analysis/thermo/thermoFBA/testCheckThermodynamicConsistency.m` →
  `deprecated/_additionalTests/testThermo/testCheckThermodynamicConsistency.m` (100% rename).
- `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasis.m`: the reproduction check
  compares the basis up to rounding; local `sameBasisUpToRounding` and `assertSameBasisControls`;
  comments.
- `test/verifiedTests/analysis/testTopology/testGreedyExtremeRayBasisResume.m`: the same, for the
  iDopaNeuroC baseline; header and comments.
- This feature's directory.

## Tests

- Test-first and diagnosis: `verification/test-first.txt`.
- Fixed, by name: `verification/test-final.txt`, three passed.
- Path: `verification/which.txt`. checkcode: `verification/checkcode.txt`. Registry:
  `verification/registry.txt`. Scope: `verification/diff-scope.txt`.

## Unresolved issues

- `known_defects.py --check` fails on this branch exactly as on `develop`, for the three headers
  #2739 fixes; it passes with #2739 applied.
- The description of #2739 is open on GitHub; the maintainer pastes the replacement text from
  `pr-note.md`.
- Name shadowing can recur while CI runs tests by file name (review.md, Out of scope).
