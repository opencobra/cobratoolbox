# REQ-048: sparse matrix operations largely missing (N10)

From: The COBRA Toolbox, feature 20261115-173718-runmat-testall-optsolver (2026-11-17). To: RunMat (spec repo where no approved spec covers it).
Found by the layer-2 probe (known REQs worked around in overlay copies) on `runmat-933f65ef7`; reproducers under `results/20261115-runmat-testall-optsolver/probe/rc/layer2/` in the COBRA repo `/home/rfleming/drive/sbgCloud/code/fork-cobratoolbox` (`repro/<id>/main.m`; MATLAB R2026a results recorded on the COBRA side in `repro/matlab-results.txt`).

## Observed

Of 48 sparse operations surveyed (`repro/N10-sparse-mtimes/survey`), 25 fail: mtimes (sparse*dense, sparse*sparse), `\`, sum, any, max/min, norm, rdivide, `A(mask)`, horzcat/vertcat, tril, diag, kron, mean, cumsum, sign; `sparse(i,j,scalar,m,n)` with empty i,j (`c7`); a sparse RHS assigned into a slice.

## COBRA trigger

solveCobraLP residual `A*x`; `solveOptSolverProblem.m:83` `tril(sparse(F))` (blocks QP solver validation); findBlockedIrrRxns.m:48; addCOBRAConstraints.m:263; MOMA; singleGeneDeletion; optimizeCbModel L1. Every model's S is sparse; 247 src files use `sparse(`.

Impact: most model and solver tests.
