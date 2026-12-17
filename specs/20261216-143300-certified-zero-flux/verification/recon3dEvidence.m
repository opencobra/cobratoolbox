% T003/T033 evidence on Recon3DModel_301: thermo flux consistency counts and time; FBA solve time.
% Set environment variable CZF_TAG to 'before' or 'after'. Run with matlab -batch.
tag = getenv('CZF_TAG');
fd = fileparts(mfilename('fullpath'));
S = load('Recon3DModel_301.mat');
model = S.model;
global CBT_LP_SOLVER
fid = fopen(fullfile(fd, ['solver-overhead-' tag '.txt']), 'w');
t = zeros(5, 1);
for k = 1:6
    t0 = tic; sol = optimizeCbModel(model); tk = toc(t0);
    if k > 1, t(k - 1) = tk; end   % first solve warms up
end
fprintf(fid, '%s; LP %s; Recon3DModel_301 FBA stat %d obj %.10g; solve times (s) %s; median %.4f\n', ...
    version, CBT_LP_SOLVER, sol.stat, sol.f, mat2str(t', 4), median(t));
fclose(fid);
save(fullfile(fd, ['recon3d-fba-' tag '.mat']), 'sol');
rng(0);
t0 = tic;
m = checkModelProperties(model, 0);
tTotal = toc(t0);
fid = fopen(fullfile(fd, ['recon3d-' tag '.txt']), 'w');
fprintf(fid, '%s; LP %s; Recon3DModel_301 checkModelProperties, rng(0)\n', version, CBT_LP_SOLVER);
fprintf(fid, 'thermo consistent %d, fwd %d, rev %d; total %.1f s\n', nnz(m.thermoFluxConsistentRxnBool), ...
    nnz(m.thermoFwdFluxConsistentRxnBool), nnz(m.thermoRevFluxConsistentRxnBool), tTotal);
if isfield(m, 'checkModelPropertiesTiming')
    for i = 1:numel(m.checkModelPropertiesTiming)
        fprintf(fid, '  step %-45s %.1f s\n', m.checkModelPropertiesTiming(i).step, m.checkModelPropertiesTiming(i).seconds);
    end
end
if isfield(m, 'thermoUndecidedRxnBool')
    fprintf(fid, 'undecided %d\n', nnz(m.thermoUndecidedRxnBool));
end
fclose(fid);
rxns = m.rxns; thermo = m.thermoFluxConsistentRxnBool; %#ok<NASGU>
save(fullfile(fd, ['recon3d-thermo-' tag '.mat']), 'rxns', 'thermo');
type(fullfile(fd, ['recon3d-' tag '.txt']))
