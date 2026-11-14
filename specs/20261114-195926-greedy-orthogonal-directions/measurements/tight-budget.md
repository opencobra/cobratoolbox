# T002 tight budget on the unmodified function

Snapshot of develop `bb0bdafd9` (no feature edits), `research/tightBudget.m`, `maxTime` 180 s, run concurrently with T011 (timing-sensitive).

```
# tightBudget, 26.1.0.3276743 (R2026a) Update 3, maxTime 180 s
budget=2 seed=20261114 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=296 elapsed=32.3
budget=2 seed=20261115 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=291 elapsed=30.9
budget=2 seed=20261116 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=316 elapsed=30.4
budget=2 seed=20261117 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=301 elapsed=30.3
budget=2 seed=20261118 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=301 elapsed=31.4
BUDGET 2: restarted in 0 of 5 seeds
budget=1 seed=20261114 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=296 elapsed=31.3
budget=1 seed=20261115 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=291 elapsed=29.9
budget=1 seed=20261116 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=316 elapsed=31.6
budget=1 seed=20261117 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=301 elapsed=30.0
budget=1 seed=20261118 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=301 elapsed=31.4
BUDGET 1: restarted in 0 of 5 seeds
budget=0.6 seed=20261114 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=296 elapsed=33.9
budget=0.6 seed=20261115 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=291 elapsed=33.7
budget=0.6 seed=20261116 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=316 elapsed=32.9
budget=0.6 seed=20261117 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=301 elapsed=32.5
budget=0.6 seed=20261118 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=301 elapsed=31.2
BUDGET 0.6: restarted in 0 of 5 seeds
budget=0.4 seed=20261114 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=296 elapsed=31.9
budget=0.4 seed=20261115 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=291 elapsed=33.1
budget=0.4 seed=20261116 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=316 elapsed=36.5
budget=0.4 seed=20261117 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=301 elapsed=34.7
budget=0.4 seed=20261118 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=301 elapsed=34.9
BUDGET 0.4: restarted in 0 of 5 seeds
budget=0.25 seed=20261114 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=296 elapsed=34.6
budget=0.25 seed=20261115 outcome=complete rays=251/251 restarts=1 timedOut=0 nLPSolves=548 elapsed=59.7
budget=0.25 seed=20261116 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=316 elapsed=34.6
budget=0.25 seed=20261117 outcome=complete rays=251/251 restarts=1 timedOut=0 nLPSolves=603 elapsed=63.3
budget=0.25 seed=20261118 outcome=complete rays=251/251 restarts=0 timedOut=0 nLPSolves=301 elapsed=33.2
BUDGET 0.25: restarted in 2 of 5 seeds
```

No budget down to 0.25 s gave at least 3 of 5 restarts. The search was continued in the T014 benchmark with bias off, which is bit-for-bit the unmodified function: 0.2 s gave 2 of 5, and **0.15 s gave 5 of 5**, the chosen budget (`measurements/benchmark.md`).
