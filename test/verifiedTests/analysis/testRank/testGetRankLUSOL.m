% The COBRAToolbox: testGetRankLUSOL.m
%
% Purpose:
%     - getRankLUSOL(A, printLevel) returns the rank of A from a LUSOL factorisation
%       (lusol_obj, threshold partial pivoting) and the row and column pivot orders p and q,
%       with p(1:rankA) independent rows and q(1:rankA) independent columns; it drops zero
%       columns before the factorisation and puts them last in q. Checks, for matrices with
%       a zero column ([0 1 2; 0 2 5] and [1 0 2; 2 0 5; 1 0 1]), without one (magic(4)), and
%       a zero matrix (zeros(2, 3), rank 0 without calling LUSOL):
%       the rank, p and q permutations, p(1:rankA) and q(1:rankA) independent, and zero
%       columns last. Before feature 20261217-190153-lusol-nullspace-accuracy, q mixed
%       positions in the reduced matrix with column indices of A ([0 1 2; 0 2 5] gave
%       q = [2; 1; 1]). The same checks are repeated on the fallback to MATLAB's LU, reached
%       by a stub lusol_obj on a temporary path.
%
% Function under test:
%     src/analysis/subspaces/rank/getRankLUSOL.m
%
% Tier (Constitution III-Coverage):
%     Tier 1 - no model, no solver; hand-built matrices and the LUSOL interface of
%     external/base/solvers/lusol.
%
% Coverage exemptions:
%     the LUSOL inform codes 3-9 (explained only at printLevel > 0), which well-posed
%     matrices do not reach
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
fileDir = fileparts(which('testGetRankLUSOL'));
cd(fileDir);

% LUSOL is provided on Linux and macOS only
prepareTest('needsUnix', true);

testMatrices = {[0 1 2; 0 2 5], [1 0 2; 2 0 5; 1 0 1], magic(4), zeros(2, 3)};
expectedRanks = [2, 2, 3, 0];

for pass = 1:2
    if pass == 2
        % the fallback: a stub lusol_obj that errors, first on the path
        stubDir = tempname;
        mkdir(stubDir);
        fid = fopen(fullfile(stubDir, 'lusol_obj.m'), 'w');
        fprintf(fid, 'function varargout = lusol_obj(varargin)\nerror(''testGetRankLUSOL:stub'', ''stub lusol_obj'');\nend\n');
        fclose(fid);
        addpath(stubDir);
        cleanupStub = onCleanup(@() removeStub(stubDir));
        passName = 'MATLAB LU fallback';
    else
        passName = 'LUSOL';
    end
    for k = 1:numel(testMatrices)
        A = testMatrices{k};
        [m, n] = size(A);
        [rankA, p, q] = getRankLUSOL(A, 0);
        label = sprintf('%s, matrix %d', passName, k);
        assert(rankA == expectedRanks(k), sprintf('%s: rank %d, expected %d', label, rankA, expectedRanks(k)));
        assert(isequal(sort(p(:))', 1:m), sprintf('%s: p is not a permutation of 1:%d', label, m));
        assert(isequal(sort(q(:))', 1:n), sprintf('%s: q is not a permutation of 1:%d', label, n));
        assert(rank(A(p(1:rankA), :)) == rankA, sprintf('%s: p(1:rankA) are not independent rows', label));
        assert(rank(A(:, q(1:rankA))) == rankA, sprintf('%s: q(1:rankA) are not independent columns', label));
        zeroColumns = find(~any(A, 1));
        nZero = numel(zeroColumns);
        assert(isequal(sort(q(n - nZero + 1:n)), zeroColumns(:)), sprintf('%s: zero columns are not last in q', label));
        fprintf('%s passed: rank %d, q = [%s]\n', label, rankA, num2str(q(:)'));
    end
end
clear cleanupStub

% change the directory
cd(currentDir)

function removeStub(stubDir)
% removes the stub lusol_obj from the path and the disk
rmpath(stubDir);
rmdir(stubDir, 's');
end
