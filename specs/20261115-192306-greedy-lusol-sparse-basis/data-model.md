# Data model

| Entity | Shape | Meaning |
|---|---|---|
| `N` (operative `S`) | `m x n` | stoichiometric matrix, already restricted and transposed for right mode as now |
| `Z` | `m x d` | LUSOL nullspace basis `getNullSpace(N')`; each column a fundamental circuit |
| private rows `r` | `1 x d` | `r_j`: row non-zero only in column `j`, largest `|Z(r_j,j)|` |
| `λ(w)` | `1 x d` | `w(r) ./ Z(r, j)` diagonal: coordinates of `w` in `Z` |
| seed | `k_s x m` | sign-definite columns of `Z` (rel. tol 1e-9), flipped to `>= 0`, as rows |
| held set | `k x m` with `Λ` (`k x d`) | kept supplied vectors, seeds, then pooled rays, with their coordinates |
| uncovered `U` | metabolite indices | not in any held ray's support and not marked unreachable |
| candidate pool | `m x c` | every pooled candidate generated, for the final matroid greedy |
| `g_k` | `m x 1` | `B'((BB')\e_k)` scaled so ray `k` per unit mass has coordinate 1 (MILP mode) |

**State transitions of a direction**: missing → (seed | pooled | MILP-exchanged | search) → kept. A pooled ray that
fails acceptance returns to missing, and the existing search fills it.
