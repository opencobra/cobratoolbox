# Quickstart: checking the duplicate-ID behaviour

Prerequisite: `initCobraToolbox(false)`. MATLAB only through the memory-capped wrapper on the
reference machine.

## 1. The example of 2026-11-27

```matlab
model = struct();
model.mets = {'A'; 'B'};
model.rxns = {'R1'; 'EX_A'; 'EX_B'; 'R1'};
model.S = sparse([-1 1 0 -1; 1 0 -1 1]);
model.lb = [0; -10; 0; 0];
model.ub = [10; 10; 10; 5];
model.c = [0; 0; 1; 0];
model.b = zeros(2, 1);
model.rev = zeros(4, 1);
findRxnIDs(model, 'R1')                       % [1; 4], with a warning
m = changeRxnBounds(model, 'R1', 0, 'u');     % ub([1 4]) == 0, with a warning
m = removeRxns(model, {'R1'});                % rxns == {'EX_A'; 'EX_B'}, with a warning
verifyModel(model, 'simpleCheck', true, 'checkDuplicateRxns', true)   % false
```

Expected: the values in the comments. A model without the fourth reaction gives today's results
and no warnings.

## 2. Tests of the five functions

```bash
specs/20261113-142115-test-backfill-tiers/tools/run_coverage.sh <list> <out.jsonl> 3600 900 6G
```

Here `<list>` holds `test|source` lines for testFindRxnIDs, testChangeRxnBounds, testRemoveRxns,
testVerifyModel and testBatchAddition. Expected: all passed, with the changed lines covered.

## 3. Whole suite

```bash
specs/20261130-122828-duplicate-rxn-ids/verification/run_suite.sh <shard> <out.jsonl>
```

Two shards are run in parallel, then failures are classified with `classify` mode (see plan,
Design 7). Expected: every failure is classified, and duplicate warnings are listed per test.
