function regenerateReferences()
% Regenerates the stored references of the greedy tests that the fix of US6 changes (feature
% 20261211-155631-fix-three-ci-tests): greedyReproductionReference.mat (ecoli fixture, P and D) and,
% only when its comparison fails, greedyIDopaNeuroCLeftBaseline.mat. Uses the calls of the tests.
% A reference is replaced only when the new result differs from it beyond the tests' tolerance or in
% a count, and only when two identically seeded runs return identical output. Every other variable
% and field of the files is kept. Prints one REGEN line per comparison. Requires gurobi.
global CBTDIR
fileDir = fullfile(CBTDIR, 'test', 'verifiedTests', 'analysis', 'testTopology');
changeCobraSolver('gurobi', 'all', 0);

% the fixture: testGreedyExtremeRayBasis, section "Reproduction of earlier releases"
sparseFixture = load(fullfile(fileDir, 'greedySparseFixture.mat'));
referenceFile = fullfile(fileDir, 'greedyReproductionReference.mat');
reference = load(referenceFile);
changed = false;
for config = {'P', 'D'}
    options = struct('printLevel', 0, 'solver', 'gurobi', 'lusolSeed', false, ...
        'remainingDirections', 'search', 'sparseBasis', strcmp(config{1}, 'D'));
    model = fixtureModel(sparseFixture);
    rng(1, 'twister');
    [Zpos, ~, status] = greedyExtremeRayBasis(model, options);
    rng(1, 'twister');
    [Zpos2, ~, status2] = greedyExtremeRayBasis(model, options);
    repeatable = isequal(Zpos, Zpos2) && status.nLPSolves == status2.nLPSolves;
    old = reference.ecoli.(config{1});
    same = sameBasis(Zpos, old.Zpos) && status.raysFound == old.raysFound && ...
        status.nLPSolves == old.nLPSolves;
    fprintf(['REGEN fixture %s: same as stored %d, repeatable %d; rays %d (stored %d), LP solves ' ...
        '%d (stored %d), non-zeros %d (stored %d), residual %.3g, target %.3g, outcome %s\n'], ...
        config{1}, same, repeatable, status.raysFound, old.raysFound, status.nLPSolves, ...
        old.nLPSolves, nnz(Zpos), nnz(old.Zpos), status.residualAbsolute, status.acceptanceTarget, ...
        status.outcome);
    if ~same && repeatable
        reference.ecoli.(config{1}).Zpos = Zpos;
        reference.ecoli.(config{1}).raysFound = status.raysFound;
        reference.ecoli.(config{1}).nLPSolves = status.nLPSolves;
        changed = true;
    end
end
if changed
    save(referenceFile, '-struct', 'reference');
    fprintf('REGEN wrote greedyReproductionReference.mat\n');
end

% iDopaNeuroC: testGreedyExtremeRayBasisResume, section 1b
dopaFile = fullfile(CBTDIR, 'papers', '2023_iDopaNeuro', 'models', 'iDopaNeuroC.mat');
baselineFile = fullfile(fileDir, 'greedyIDopaNeuroCLeftBaseline.mat');
loaded = load(dopaFile);
S = loaded.iDopaNeuroC.S(:, loaded.iDopaNeuroC.SConsistentRxnBool);
dopa = struct('S', S, 'SConsistentRxnBool', true(size(S, 2), 1));
baseline = load(baselineFile);
dopaOptions = struct('printLevel', 0, 'leftRight', 'left', 'maxNewBasisTime', 30, 'maxTime', 180, ...
    'orthogonalBias', false, 'sparseBasis', false, 'lusolSeed', false, 'remainingDirections', 'search');
rng(20261025, 'twister');
[Zpos, Z, status] = greedyExtremeRayBasis(dopa, dopaOptions);
counts = {'raysFound', 'nTargetedObjectives', 'raysRejectedForDependence', 'nRestarts'};
sameCounts = all(cellfun(@(f) isequal(status.(f), baseline.status.(f)), counts));
same = sameBasis(Zpos, baseline.Zpos) && sameBasis(Z, baseline.Z) && sameCounts;
fprintf(['REGEN iDopaNeuroC: same as stored %d (Zpos %d, Z %d, counts %d); rays %d, targeted %d, ' ...
    'rejected %d, restarts %d, sign retries %d, outcome %s\n'], same, ...
    sameBasis(Zpos, baseline.Zpos), sameBasis(Z, baseline.Z), sameCounts, status.raysFound, ...
    status.nTargetedObjectives, status.raysRejectedForDependence, status.nRestarts, ...
    status.nSignRetries, status.outcome);
if ~same
    rng(20261025, 'twister');
    [Zpos2, Z2, status2] = greedyExtremeRayBasis(dopa, dopaOptions);
    repeatable = isequal(Zpos, Zpos2) && isequal(Z, Z2) && status.nRestarts == 0 && ...
        status2.nRestarts == 0;
    fprintf('REGEN iDopaNeuroC: repeatable %d\n', repeatable);
    if repeatable
        baseline.Zpos = Zpos;
        baseline.Z = Z;
        baseline.status = status;
        save(baselineFile, '-struct', 'baseline');
        fprintf('REGEN wrote greedyIDopaNeuroCLeftBaseline.mat\n');
    end
end
end

function model = fixtureModel(sparseFixture)
% the model the test builds from the fixture
model = struct('S', sparseFixture.S, 'SConsistentRxnBool', true(size(sparseFixture.S, 2), 1));
end

function same = sameBasis(A, B)
% the tests' sameBasisUpToRounding
same = isequal(size(A), size(B));
if same
    tol = 1e-12*max(1, full(max(abs(B(:)))));
    same = isequal(abs(A) > tol, abs(B) > tol) && full(max(abs(A(:) - B(:)))) <= tol;
end
end
