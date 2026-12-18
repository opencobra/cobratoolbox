% Closed-network check on Recon3DModel_301 (suggested by the user, 2026-12-16).
% With every exchange reaction fixed to 0, steady-state flux lies in null(S(:, internal)):
%  - with all internal reactions reversible, a reaction is flux consistent exactly when it is in
%    the support of a nullspace basis (LUSOL, getNullSpace), support taken above a tolerance;
%  - by the loop law no nonzero flux is thermodynamically feasible, so findThermoConsistentFluxSubset
%    must report no reaction.
% CLOSED_CODE = develop | feature | probeB selects the code (develop: git show HEAD versions in front of
% the path; probeB: the scratchpad fixes in front of the tree). Writes closed-check-<code>.txt and .mat.
fd = fileparts(mfilename('fullpath'));
code = getenv('CLOSED_CODE');
switch code
    case 'develop'
        addpath(genpath('/tmp/claude-1000/s/819625332921/scratchpad/orig/src'), '-begin');
    case 'probeB'
        addpath('/tmp/claude-1000/s/819625332921/scratchpad/probeB', '-begin');
end
rehash path
S0 = load('Recon3DModel_301.mat');
model = S0.model;
[~, n] = size(model.S);
% internal reactions as checkModelProperties defines them (findSExRxnInd)
model = findSExRxnInd(model, size(model.S, 1), 0);
internal = model.SIntRxnBool;
closed = model;
closed.lb(~internal) = 0;
closed.ub(~internal) = 0;
part = getenv('CLOSED_PART');   % '' = all; 'thermo' = only the checkModelProperties part
out = fopen(fullfile(fd, ['closed-check-' code strrep(['-' part], '-', repmat('-', 1, ~isempty(part))) '.txt']), 'w');
fprintf(out, '%s; code %s; cycleFreeFlux %s\n', version, code, which('cycleFreeFlux'));
fprintf(out, 'Recon3DModel_301: %d reactions, %d internal (SIntRxnBool), exchanges fixed to 0\n', n, nnz(internal));

% nullspace support, column-scaled basis
if ~strcmp(part, 'thermo')
t0 = tic;
[Z, rankS] = getNullSpace(model.S(:, internal), 0);
Z = Z * spdiags(1 ./ max(abs(Z), [], 1)', 0, size(Z, 2), size(Z, 2));
rowMax = full(max(abs(Z), [], 2));
fprintf(out, 'nullspace of S(:, internal): rank %d, dimension %d, |S Z|inf %.2e (%.1f s)\n', rankS, size(Z, 2), ...
    norm(model.S(:, internal) * Z, inf), toc(t0));
edges = [0 1e-15 1e-12 1e-10 1e-8 1e-6 1e-4 1e-2 1 Inf];
counts = histcounts(rowMax, edges);
fprintf(out, 'row max |Z| (columns scaled to max 1), counts per interval:\n');
for k = 1:numel(counts)
    fprintf(out, '  [%g, %g): %d\n', edges(k), edges(k + 1), counts(k));
end
tols = [1e-12 1e-10 1e-9 1e-8 1e-6 1e-4];
supportAt = false(nnz(internal), numel(tols));
for k = 1:numel(tols)
    supportAt(:, k) = rowMax > tols(k);
end
intIdx = find(internal);

% flux consistency, closed and reversible
rev = closed;
rev.lb(internal) = -1000;
rev.ub(internal) = 1000;
t0 = tic;
[~, fcRev] = findFluxConsistentSubset(rev, struct(), 0);
tRev = toc(t0);
fcRevInt = fcRev(internal);
fprintf(out, '\nclosed, internal reversible: flux consistent %d internal (%.1f s)\n', nnz(fcRevInt), tRev);
for k = 1:numel(tols)
    fprintf(out, '  support at tol %-6g %5d; consistent but not supported %4d; supported but not consistent %4d\n', ...
        tols(k), nnz(supportAt(:, k)), nnz(fcRevInt & ~supportAt(:, k)), nnz(~fcRevInt & supportAt(:, k)));
end

else
supportAt = rowMaxSupport(model, internal);
tols = 1e-9;
end
% flux consistency and thermodynamic consistency, closed with the original bounds
rng(0);
t0 = tic;
mc = checkModelProperties(closed, 2);
tCmp = toc(t0);
fcInt = mc.fluxConsistentRxnBool(internal);
fprintf(out, '\nclosed, original bounds (checkModelProperties, rng(0), %.1f s):\n', tCmp);
fprintf(out, '  flux consistent %d internal; of them not in the support at 1e-9: %d\n', nnz(fcInt), nnz(fcInt & ~supportAt(:, tols == 1e-9)));
if isfield(mc, 'thermoFluxConsistentRxnBool')
    th = mc.thermoFluxConsistentRxnBool;
    fprintf(out, '  thermodynamically consistent %d (fwd %d, rev %d); expected 0 by the loop law\n', nnz(th), ...
        nnz(mc.thermoFwdFluxConsistentRxnBool), nnz(mc.thermoRevFluxConsistentRxnBool));
    fprintf(out, '  of them internal %d, exchange %d\n', nnz(th & internal), nnz(th & ~internal));
else
    th = [];
    fprintf(out, '  thermoFluxConsistentRxnBool not returned\n');
end
if isfield(mc, 'checkModelPropertiesTiming')
    for i = 1:numel(mc.checkModelPropertiesTiming)
        fprintf(out, '    step %-40s %.1f s\n', mc.checkModelPropertiesTiming(i).step, mc.checkModelPropertiesTiming(i).seconds);
    end
end
fclose(out);
rxns = model.rxns; %#ok<NASGU>
if strcmp(part, 'thermo')
    save(fullfile(fd, ['closed-check-' code '-thermo.mat']), 'rxns', 'internal', 'th', 'fcInt', 'intIdx');
else
    save(fullfile(fd, ['closed-check-' code '.mat']), 'rxns', 'internal', 'rowMax', 'fcRev', 'th', 'fcInt', 'intIdx');
end

function supportAt = rowMaxSupport(model, internal)
% support of the column-scaled LUSOL nullspace basis of S(:, internal) at tolerance 1e-9
Z = getNullSpace(model.S(:, internal), 0);
Z = Z * spdiags(1 ./ max(abs(Z), [], 1)', 0, size(Z, 2), size(Z, 2));
supportAt = full(max(abs(Z), [], 2)) > 1e-9;
end
