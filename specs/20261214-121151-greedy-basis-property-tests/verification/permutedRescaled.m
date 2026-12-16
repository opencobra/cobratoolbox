% permutedRescaled (T013, SC-004): another valid basis passes. For each configuration the rewritten
% sections run, the returned rays are permuted and each is multiplied by a random positive factor in
% [0.5, 10]; the extracted assertValidBasis (byte-identical to the tests) must still pass on it.
here = fileparts(mfilename('fullpath'));
run(fullfile(here, 'extractAssertValidBasis.m'));
testDir = fullfile(fileparts(which('initCobraToolbox')), 'test', 'verifiedTests', 'analysis', 'testTopology');
ecoli = getDistributedModel('ecoli_core_model.mat');
sf = load(fullfile(testDir, 'greedySparseFixture.mat'));
offBase = struct('printLevel', 0, 'maxNewBasisTime', 60, 'orthogonalBias', false, 'sparseBasis', false, ...
    'lusolSeed', false, 'remainingDirections', 'search');
sparseModel = struct('S', sf.S, 'SConsistentRxnBool', true(size(sf.S, 2), 1));
cases = {
    'bias off, left', struct('S', ecoli.S, 'SConsistentRxnBool', true(size(ecoli.S, 2), 1)), setfield(offBase, 'leftRight', 'left'), 20261114 %#ok<SFLD>
    'bias off, right', struct('S', ecoli.S', 'SConsistentRxnBool', true(size(ecoli.S, 1), 1)), setfield(offBase, 'leftRight', 'right'), 20261115 %#ok<SFLD>
    'search settings P', sparseModel, struct('printLevel', 0, 'lusolSeed', false, 'remainingDirections', 'search', 'sparseBasis', false), 1
    'search settings D', sparseModel, struct('printLevel', 0, 'lusolSeed', false, 'remainingDirections', 'search', 'sparseBasis', true), 1};
dopaFile = fullfile(fileparts(which('initCobraToolbox')), 'papers', '2023_iDopaNeuro', 'models', 'iDopaNeuroC.mat');
if isfile(dopaFile)
    loaded = load(dopaFile);
    S = loaded.iDopaNeuroC.S(:, loaded.iDopaNeuroC.SConsistentRxnBool);
    cases(end + 1, :) = {'iDopaNeuroC', struct('S', S, 'SConsistentRxnBool', true(size(S, 2), 1)), ...
        struct('printLevel', 0, 'leftRight', 'left', 'maxNewBasisTime', 30, 'maxTime', 180, ...
        'orthogonalBias', false, 'sparseBasis', false, 'lusolSeed', false, 'remainingDirections', 'search'), 20261025};
end
stream = RandStream('twister', 'Seed', 20261214);
for c = 1:size(cases, 1)
    [label, model, param, seed] = cases{c, :};
    rng(seed, 'twister');
    [Zpos, ~, status] = greedyExtremeRayBasis(model, param);
    if isfield(param, 'leftRight') && strcmp(param.leftRight, 'right')
        nRays = size(Zpos, 2);
        order = randperm(stream, nRays);
        factors = 0.5 + 9.5*rand(stream, 1, nRays);
        other = Zpos(:, order) .* factors;
    else
        nRays = size(Zpos, 1);
        order = randperm(stream, nRays);
        factors = 0.5 + 9.5*rand(stream, nRays, 1);
        other = Zpos(order, :) .* factors;
    end
    assert(~isequal(other, Zpos), '%s: the altered basis must differ from the returned one.', label);
    verdict = assertValidBasis(model, other, status, param, [label ' (permuted, rescaled)'], true, false);
    fprintf('%-20s %3d rays permuted and rescaled: failed=''%s''  %s\n', label, nRays, verdict.failed, verdict.message);
    assert(isempty(verdict.failed), '%s', verdict.message);
end
fprintf('T013 (SC-004): every permuted, positively rescaled basis passes.\n');
