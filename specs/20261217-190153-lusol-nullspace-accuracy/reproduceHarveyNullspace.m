% Reproducibility check for feature 20261217-190153-lusol-nullspace-accuracy (SC-001).
%
% Computes the left nullspace of Harvey's stoichiometrically consistent N, that is the
% nullspace of N' (78,381 x 57,983), with getNullSpace and its default options, and
% prints the number of columns, the relative residual (max over columns z of
% max|N'z| / max|z|), whether the warning getNullSpace:inaccurate was raised, and the time.
%
% Data: harveyNL.mat with variable N = S(SConsistentMetBool, SConsistentRxnBool) of the
% 098 base whole-body model (see feature 20261217-001148, exploration). The file is not
% in the repository, so this check is a documented script, not an automated test; set
% the environment variable SPC_SCRATCH to the folder that holds harveyNL.mat.
%
% Expected output: reproduceHarveyNullspace-expected.md.

dataDir = getenv('SPC_SCRATCH');
load([dataDir filesep 'harveyNL.mat'], 'N');
fprintf('N'' is %d x %d with %d nonzeros\n', size(N, 2), size(N, 1), nnz(N));
lastwarn('');
t = tic;
[Z, rankNt, residual] = getNullSpace(N', 0);
elapsed = toc(t);
[~, warnId] = lastwarn;
fprintf('RESULT columns %d, rank %d, relative residual %.3g, max|N''Z| %.3g, warning ''%s'', %.1f s\n', ...
    size(Z, 2), rankNt, residual, full(max(max(abs(N' * Z)))), warnId, elapsed);
