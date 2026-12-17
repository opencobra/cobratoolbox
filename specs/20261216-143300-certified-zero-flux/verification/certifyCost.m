% T028 (SC-008): cost of certifyFluxSigns on the Recon3DModel_301 FBA vector (gurobi vertex, T003),
% median of 5, against the median FBA solve time recorded in solver-overhead-before.txt (limit 10%).
fd = fileparts(mfilename('fullpath'));
S = load('Recon3DModel_301.mat');
model = S.model;
F = load(fullfile(fd, 'recon3d-fba-before.mat'));
v = F.sol.v;
t = zeros(6, 1);
for k = 1:6
    t0 = tic;
    [signClass, margin, report] = certifyFluxSigns(model, v);
    t(k) = toc(t0);
end
t = t(2:end);   % first call warms up
overheadText = fileread(fullfile(fd, 'solver-overhead-before.txt'));
fbaMedian = str2double(regexp(overheadText, 'median ([0-9.]+)', 'tokens', 'once'));
fid = fopen(fullfile(fd, 'certify-cost.txt'), 'w');
fprintf(fid, '%s; certifyFluxSigns on the Recon3DModel_301 FBA vector of T003\n', version);
fprintf(fid, 'zero %d, forward %d, reverse %d, undecided %d, forced by bounds %d; method %s; witness feasible %d\n', ...
    report.nZero, report.nForward, report.nReverse, report.nUndecided, report.nForcedByBounds, report.method, ...
    report.witnessFeasible);
fprintf(fid, 'residual before %.3g, after %.3g; max certified margin %.3g\n', report.residualBefore, ...
    report.residualAfter, max([0; margin(signClass == 1 | signClass == -1)]));
fprintf(fid, 'certify times (s) %s; median %.4f; FBA median %.4f; ratio %.1f%% (limit 10%%)\n', ...
    mat2str(t', 3), median(t), fbaMedian, 100 * median(t) / fbaMedian);
fclose(fid);
type(fullfile(fd, 'certify-cost.txt'))
