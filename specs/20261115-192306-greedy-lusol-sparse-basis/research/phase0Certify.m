% Phase 0 (research only): exchange certificate (protoCertify) for the option-g basis on Recon3T fullRankFR.
% Checks every ray with support >= 7 (the LUSOL seed rays below that are support-minimal circuits of size <= 6).
recon3tFile = '/home/rfleming/drive/sbgCloud/projects/variationalKinetics/repo/data/interim/Recon3T_problem_3_fullRankFR.mat';
X = load(recon3tFile, 'model'); N = X.model.S(:, X.model.SConsistentRxnBool); clear X
R = protoRemaining(N, 'g', 1, 10, 0);
fprintf('basis: complete %d nnz %d\n', R.complete, R.nnz);
C = protoCertify(N, R.Zpos, 7, 300);
improvable = [C.bestExchange] < [C.support];
fprintf('CERTIFY: checked %d rays, improvable %d, sum support %d, sum best replacement %g\n', numel(C), nnz(improvable), sum([C.support]), sum(min([C.support], [C.bestExchange])));
save(fullfile(fileparts(mfilename('fullpath')), 'phase0Certify.mat'), 'C');
