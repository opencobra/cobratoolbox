function describeAltered(fileDir)
% Prints how basisDifference describes altered copies of the two stored greedy references, an
% example of the full failure message, and runEnvironment() (feature
% 20261211-155631-fix-three-ci-tests, US4). The last two local functions are generated from
% testGreedyExtremeRayBasis.m, byte for byte; verification/test-us4.txt records the check against
% both tests.
reference = load(fullfile(fileDir, 'greedyReproductionReference.mat'));
describe('ecoli P Zpos', reference.ecoli.P.Zpos);
B = reference.ecoli.P.Zpos;
removedEntry = B;
removedEntry(find(B, 1)) = 0;
fprintf('DESCRIBE example message: %s\n', sprintf(['%s, %s: the reproduction settings must give ' ...
    'the release''s output bit for bit. Basis: %s; rays found %d (reference %d); LP solves %d ' ...
    '(reference %d); %s.'], 'ecoli', 'P', basisDifference(removedEntry, B), 11, ...
    reference.ecoli.P.raysFound, 11, reference.ecoli.P.nLPSolves, runEnvironment()));
baseline = load(fullfile(fileDir, 'greedyIDopaNeuroCLeftBaseline.mat'));
describe('iDopaNeuroC Zpos', baseline.Zpos);
describe('iDopaNeuroC Z', baseline.Z);
fprintf('DESCRIBE environment: %s\n', runEnvironment());
end

function describe(name, B)
tol = 1e-12 * max(1, full(max(abs(B(:)))));
nonZero = find(B, 1);
zeroEntry = find(B == 0, 1);
changedValue = B;
changedValue(nonZero) = changedValue(nonZero) + 10 * tol;
removedEntry = B;
removedEntry(nonZero) = 0;
addedEntry = B;
addedEntry(zeroEntry) = 10 * tol;
fprintf('DESCRIBE %s, unchanged: %s\n', name, basisDifference(B, B));
fprintf('DESCRIBE %s, one value + 10 tol: %s\n', name, basisDifference(changedValue, B));
fprintf('DESCRIBE %s, one entry removed: %s\n', name, basisDifference(removedEntry, B));
fprintf('DESCRIBE %s, one entry added: %s\n', name, basisDifference(addedEntry, B));
fprintf('DESCRIBE %s, one column removed: %s\n', name, basisDifference(B(:, 2:end), B));
end

function text = basisDifference(A, B)
% How the basis A differs from the reference B, for a failure message, with the tolerance of
% sameBasisUpToRounding: the sizes when they differ; otherwise the number of entries in the support
% of only one, the number of rows with an entry beyond tol, the largest difference and tol
% (feature 20261211-155631-fix-three-ci-tests, US4).
if ~isequal(size(A), size(B))
    text = sprintf('size %dx%d, reference %dx%d', size(A, 1), size(A, 2), size(B, 1), size(B, 2));
    return
end
tol = 1e-12 * max(1, full(max(abs(B(:)))));
difference = abs(A - B);
text = sprintf(['size %dx%d as the reference, %d entries in the support of only one, %d rows ' ...
    'differ beyond tol, largest difference %.3g, tol %.3g'], size(A, 1), size(A, 2), ...
    full(nnz(xor(abs(A) > tol, abs(B) > tol))), full(nnz(any(difference > tol, 2))), ...
    full(max(difference(:))), tol);
end

function text = runEnvironment()
% The MATLAB release, the gurobi version and the LP tolerances in effect, for a failure message.
% The LP solves of greedyExtremeRayBasis take feasTol and optTol from the global LP parameters, so a
% value left by an earlier test of the suite would show here. The gurobi version is read from the
% gurobi path (getCobraSolverVersion); 'unknown' when it cannot be read.
try
    gurobiVersion = getCobraSolverVersion('gurobi', 0);
catch
    gurobiVersion = '';
end
if isempty(gurobiVersion)
    gurobiVersion = 'unknown';
end
[feasTol, optTol] = getCobraSolverParams('LP', {'feasTol', 'optTol'});
text = sprintf('MATLAB %s, gurobi %s, LP feasTol %g, optTol %g', version('-release'), gurobiVersion, ...
    feasTol, optTol);
end
