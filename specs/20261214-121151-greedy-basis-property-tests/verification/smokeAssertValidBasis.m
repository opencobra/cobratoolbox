% smokeAssertValidBasis (T007): the extracted assertValidBasis accepts the basis of every configuration
% the rewritten sections run (research R3), accepts an empty basis of a matrix with nullity 0, and
% reports an incomplete run as 'incomplete'.
here = fileparts(mfilename('fullpath'));
run(fullfile(here, 'extractAssertValidBasis.m'));
testDir = fullfile(fileparts(which('initCobraToolbox')), 'test', 'verifiedTests', 'analysis', 'testTopology');
ecoli = getDistributedModel('ecoli_core_model.mat');
sf = load(fullfile(testDir, 'greedySparseFixture.mat'));
cases = {};
offBase = struct('printLevel', 0, 'maxNewBasisTime', 60, 'orthogonalBias', false, 'sparseBasis', false, ...
    'lusolSeed', false, 'remainingDirections', 'search');
cases(end + 1, :) = {'bias off, left', struct('S', ecoli.S, 'SConsistentRxnBool', true(size(ecoli.S, 2), 1)), ...
    setfield(offBase, 'leftRight', 'left'), 20261114}; %#ok<SFLD>
cases(end + 1, :) = {'bias off, right', struct('S', ecoli.S', 'SConsistentRxnBool', true(size(ecoli.S, 1), 1)), ...
    setfield(offBase, 'leftRight', 'right'), 20261115}; %#ok<SFLD>
sparseModel = struct('S', sf.S, 'SConsistentRxnBool', true(size(sf.S, 2), 1));
for config = {'P', 'D'}
    cases(end + 1, :) = {['search settings ' config{1}], sparseModel, struct('printLevel', 0, 'lusolSeed', false, ...
        'remainingDirections', 'search', 'sparseBasis', strcmp(config{1}, 'D')), 1}; %#ok<SAGROW>
end
dopaFile = fullfile(fileparts(which('initCobraToolbox')), 'papers', '2023_iDopaNeuro', 'models', 'iDopaNeuroC.mat');
if isfile(dopaFile)
    loaded = load(dopaFile);
    S = loaded.iDopaNeuroC.S(:, loaded.iDopaNeuroC.SConsistentRxnBool);
    cases(end + 1, :) = {'iDopaNeuroC', struct('S', S, 'SConsistentRxnBool', true(size(S, 2), 1)), ...
        struct('printLevel', 0, 'leftRight', 'left', 'maxNewBasisTime', 30, 'maxTime', 180, ...
        'orthogonalBias', false, 'sparseBasis', false, 'lusolSeed', false, 'remainingDirections', 'search'), 20261025};
end
for c = 1:size(cases, 1)
    [label, model, param, seed] = cases{c, :};
    rng(seed, 'twister');
    [Zpos, ~, status] = greedyExtremeRayBasis(model, param);
    verdict = assertValidBasis(model, Zpos, status, param, label, true, false);
    fprintf('%-20s failed=''%s''  %s\n', label, verdict.failed, verdict.message);
    assert(isempty(verdict.failed), '%s', verdict.message);
end

% nullity 0: an empty basis of a matrix of full row rank is valid
fullRank = struct('S', sparse([1 0 1; 0 1 1]), 'SConsistentRxnBool', true(3, 1));
verdict = assertValidBasis(fullRank, sparse(0, 2), struct('outcome', 'complete', 'raysFound', 0), ...
    struct('printLevel', 0), 'nullity 0', true, false);
fprintf('%-20s failed=''%s''  %s\n', 'nullity 0', verdict.failed, verdict.message);
assert(isempty(verdict.failed), '%s', verdict.message);

% an incomplete run is reported as such
verdict = assertValidBasis(sparseModel, sparse(0, size(sparseModel.S, 1)), struct('outcome', 'incomplete', 'raysFound', 0), ...
    struct('printLevel', 0), 'incomplete run', true, false);
fprintf('%-20s failed=''%s''  %s\n', 'incomplete run', verdict.failed, verdict.message);
assert(strcmp(verdict.failed, 'incomplete'), '%s', verdict.message);
fprintf('T007: all smoke checks passed.\n');
