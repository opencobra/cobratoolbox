% recordRecon3TFixture  Task T002 (feature 20261115-192306-greedy-lusol-sparse-basis). Builds the slim test fixture
% test/verifiedTests/analysis/testTopology/greedyRecon3TfullRankFR.mat: the internal stoichiometric matrix N of the
% variationalKinetics instance Recon3T_problem_3_fullRankFR, and its provenance (research R5).
src = '/home/rfleming/drive/sbgCloud/projects/variationalKinetics/repo/data/interim/Recon3T_problem_3_fullRankFR.mat';
X = load(src, 'model');
N = X.model.S(:, X.model.SConsistentRxnBool);
clear X
info = dir(src);
[i, j, v] = find(N);
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(typecast([double(i); double(j); v], 'uint8'));
provenance = struct('sourceFile', src, 'sourceBytes', info.bytes, 'sourceDate', info.date, ...
    'extraction', 'N = model.S(:, model.SConsistentRxnBool)', 'size', size(N), 'nnz', nnz(N), ...
    'sumAbs', full(sum(abs(N(:)))), 'sha256OfFindTriples', lower(reshape(dec2hex(typecast(md.digest(), 'uint8'))', 1, [])), ...
    'leftNullity', 236, 'created', char(datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyy-MM-dd''T''HH:mm:ss''Z''')), ...
    'feature', '20261115-192306-greedy-lusol-sparse-basis');
here = fileparts(mfilename('fullpath'));
out = fullfile(here, '..', '..', '..', 'test', 'verifiedTests', 'analysis', 'testTopology', 'greedyRecon3TfullRankFR.mat');
save(out, 'N', 'provenance', '-v7');
f = dir(out);
fprintf('Wrote %s: %.3f MB, N %dx%d nnz %d, sha256 %s\n', out, f.bytes/1e6, size(N), nnz(N), provenance.sha256OfFindTriples);
assert(f.bytes <= 0.2e6, 'fixture larger than 0.2 MB');
