% The COBRAToolbox: testNullSpaceOperator.m
%
% Purpose:
%     - nullSpaceOperator(S, scale, printLevel, lusolOptions) factorises S' with LUSOL
%       (lusol_obj) and returns a structure (Cinv, L, p, q, rank) from which
%       nullSpaceOperatorApply builds W with S*W = 0. Checks, on a hand-built matrix of
%       rank 2 and nullity 2:
%       (a) scale = 1 (the default): rank 2 and max|S*W| <= 1e-12 for W of full column rank
%       (b) scale = 0: the same (this option always failed before feature
%           20261217-190153-lusol-nullspace-accuracy, because A and Cinv were defined only
%           when scaling)
%       (c) lusolOptions (threshold rook pivoting, Ltol1 1.5) are passed through: same rank
%       (d) a dense S is accepted
%
% Function under test:
%     src/analysis/subspaces/nullspace/nullSpaceOperator.m
%
% Tier (Constitution III-Coverage):
%     Tier 1 - no model, no solver; hand-built sparse matrix and the LUSOL interface of
%     external/base/solvers/lusol.
%
% Coverage exemptions:
%     the glnxa86 (32-bit) and Windows branches, and the LUSOL inform codes 3-9, which a
%     small well-posed matrix does not reach
%
% Known defects documented (NOT tested, NOT fixed here):
%     None found.
%
% Authors:
%     - Generated for feature 20261113-142115-test-backfill-tiers, 2026-11-15 (quarantined).
%     - Ronan Fleming, feature 20261217-190153-lusol-nullspace-accuracy, Dec 2026:
%       quarantine lifted, assertions added.

% save the current path
currentDir = pwd;

% initialize the test
fileDir = fileparts(which('testNullSpaceOperator'));
cd(fileDir);

% nullSpaceOperator uses LUSOL, which COBRA provides on Linux and macOS only
prepareTest('needsUnix', true);

S = sparse([1 -1 0 0; 0 1 -1 0]);
expectedRank = 2;
nullity = size(S, 2) - expectedRank;
residualTol = 1e-12;

% (a) and (b): both scaling options give the rank and a nullspace basis
for scale = [1, 0]
    nullS = nullSpaceOperator(S, scale, 0);
    assert(nullS.rank == expectedRank, sprintf('scale %d: rank %d, expected %d', scale, nullS.rank, expectedRank));
    W = nullSpaceOperatorApply(nullS, speye(nullity));
    assert(isequal(size(W), [size(S, 2), nullity]), sprintf('scale %d: W has the wrong size', scale));
    assert(rank(full(W)) == nullity, sprintf('scale %d: W is not of full column rank', scale));
    residual = full(max(max(abs(S * W))));
    assert(residual <= residualTol, sprintf('scale %d: max|S*W| = %.2g', scale, residual));
    fprintf('scale %d passed: rank %d, max|S*W| %.2g\n', scale, nullS.rank, residual);
end

% (c) caller's LUSOL options are passed through
nullS = nullSpaceOperator(S, 1, 0, struct('pivot', 'TRP', 'Ltol1', 1.5));
assert(nullS.rank == expectedRank, '(c) rank with threshold rook pivoting');
W = nullSpaceOperatorApply(nullS, speye(nullity));
assert(full(max(max(abs(S * W)))) <= residualTol, '(c) max|S*W| with threshold rook pivoting');
fprintf('(c) passed: lusolOptions pivot TRP, Ltol1 1.5\n');

% (d) a dense S is converted
nullS = nullSpaceOperator(full(S), 0, 0);
assert(nullS.rank == expectedRank, '(d) rank of a dense S');
fprintf('(d) passed: dense S\n');

% change the directory
cd(currentDir)
