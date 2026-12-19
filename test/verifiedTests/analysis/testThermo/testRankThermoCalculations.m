% Check participant limits, exact conditioning, noisy ranks and overlap.
% Function under test: rankThermoCalculations.m
% Tier 1, small deterministic inputs without a solver.
% Coverage exemptions: none intended for the new path.
% Authors: COBRA Toolbox contributors, 2026-12-17.

currentDir = pwd;
fileDir = fileparts(mfilename('fullpath'));
cd(fileDir);
prepareTest();

%% A shared reference with zero variance leaves three nontrivial observables.
[model, fit, opts] = makeDesign(3);
fit.speciesFactor = [chol([9 8.1 0; 8.1 9 0; 0 0 4], 'lower'); zeros(1, 3)];
orders = perms(1:3);
for i = 1:6
    permutation = orders(i, :);
    query = model;
    query.S = model.S(:, permutation);
    query.rxns = model.rxns(permutation);
    fit.rxns = query.rxns;
    [met, rxn, coverage] = rankThermoCalculations(query, {fit}, opts);
    assert(isequal(met.id, ["A";"C";"B"]));
    assert(norm(met.gain - [16.29; 4; 1.71], inf) < 1e-6);
    assert(norm(rxn.gain - met.gain, inf) < 1e-6 && norm(rxn.afterFormation, inf) < 1e-6);
    assert(isequal(coverage.metaboliteOrders{3}, ["A";"B";"C"]));
    assert(all(diff(coverage.remaining) <= 1e-6));
end
%% Direct conditioning of every prefix and every possible next choice.
F = fit.speciesFactor(1:3, :);
C = F * F';
selection = zeros(1, 3);
for i = 1:3
    remaining = setdiff(1:3, selection(1:i-1));
    benefits = sum(C(:, remaining).^2, 1) ./ diag(C(remaining, remaining))';
    assert(abs(max(benefits) - met.gain(i)) < 1e-6);
    selection(i) = find(opts.species.id == met.id(i));
    chosen = selection(1:i);
    C = F * F' - F * F(chosen, :)' * pinv(F(chosen, :) * F(chosen, :)') * F(chosen, :) * F';
    assert(abs(trace(C) - met.remaining(i)) < 1e-6);
end
[model, fit, opts] = makeDesign(100);
[met, rxn] = rankThermoCalculations(model, {fit, fit}, opts);
assert(height(met) == 100 && height(rxn) == 100 && all(met.rank == (1:100)'));
assert(numel(unique(rxn.id)) == 100 && all(rxn.afterFormation == 0, 'all'));
%% Count the net column before canonicalisation, masks or chemistry filters.
[model, fit, opts] = makeDesign(7);
model.S = sparse([[-6; ones(6,1); 0] [-7; ones(7,1)] zeros(8,1)]);
model.rxns = {'seven'; 'eight'; 'cancelled'};
model.SIntRxnBool = true(3, 1);
model.transportRxnBool = false(3, 1);
fit.rxns = model.rxns;
fit.support = true(3, 1);
[~, rxn, coverage] = rankThermoCalculations(model, {fit}, opts);
assert(isequal(coverage.participantCount, [7; 8; 0]) && height(rxn) == 1);
model.S = -2 * model.S;
opts.species.anchored(:) = false;
[met, reversed] = rankThermoCalculations(model, {fit}, opts);
assert(isempty(met) && isequal(rxn.id, reversed.id));
fit.speciesFactor(1) = NaN;
[~, ~, coverage] = rankThermoCalculations(model, {fit}, opts);
assert(coverage.status == "invalidCovariance");
%% Unsupported variants and a zero trace must be visible to the caller.
[model, fit, opts] = makeDesign(3);
originalFit = fit;
fit.support(:) = false;
[~, ~, coverage] = rankThermoCalculations(model, {originalFit, fit}, opts);
assert(coverage.status == "emptyIntersection");
fit = originalFit;
fit.speciesFactor(:) = 0;
[~, ~, coverage] = rankThermoCalculations(model, {fit}, opts);
assert(coverage.status == "zeroTotalVariant");
[~, ~, coverage] = rankThermoCalculations(model, {[]}, opts);
assert(coverage.status == "missingVariant");
[~, ~, coverage] = rankThermoCalculations(model, {originalFit}, opts);
assert(norm(coverage.sensitivity(5).joint.remaining(end) - 1.5) < 1e-6);
assert(coverage.sensitivity(3).joint.remaining(end) < 1.5);
%% Reversal, scaling and duplicate source links must not create another candidate.
model.S(:, 4) = -2 * model.S(:, 1);
model.rxns{4} = 'duplicate';
model.SIntRxnBool(4) = true;
model.transportRxnBool(4) = false;
fit = originalFit;
fit.rxns = model.rxns;
fit.support(4) = true;
[~, result, coverage] = rankThermoCalculations(model, {fit}, opts);
assert(height(result) == 3 && nnz(coverage.exclusions.reason == "duplicate") == 1);
assert(contains(result.source(1), 'duplicate'));

cd(currentDir);

function [model, fit, opts] = makeDesign(n)
ids = ["M" + compose("%03d", (1:n)'); "Z"];
if n == 3
    ids(1:3) = ["A";"B";"C"];
end
model.S = sparse([-eye(n); ones(1,n)]);
model.rxns = cellstr("r" + ids(1:n));
model.mets = cellstr(ids);
model.metFormulas = repmat({'H2O'}, n+1, 1);
model.metCharges = zeros(n+1, 1);
model.SIntRxnBool = true(n, 1);
model.transportRxnBool = false(n, 1);
opts.modelID = 'toy';
opts.reference = 'fixture';
opts.conditions = 'aqueous 298.15 K';
opts.species = table(ids, repmat("aq", n+1, 1), ids + ".mol", true(n+1,1), ...
    [true(n,1); false], 'VariableNames', {'id','state','structure','validated','anchored'});
fit = struct('speciesFactor', [eye(n);zeros(1,n)], 'support', true(n,1), ...
    'estimator','fixture','representation','fragments','evidenceID','toy-1', ...
    'mets',{model.mets},'rxns',{model.rxns},'reference','fixture');
end
