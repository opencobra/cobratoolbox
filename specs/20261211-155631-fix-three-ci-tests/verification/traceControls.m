function traceControls(fileDir)
% Prints the traces reproductionTrace gives for the altered copies of assertTraceControls, the
% objective digests of every LP of the P search on this machine (to compare with a CI trace), and
% the LP parameters not at their default (feature 20261211-155631-fix-three-ci-tests, US5). The
% three local functions after this one are generated from testGreedyExtremeRayBasis.m, byte for
% byte; verification/test-us5.txt records the check.
fixture = load(fullfile(fileDir, 'greedySparseFixture.mat'));
model = struct('S', fixture.S, 'SConsistentRxnBool', true(size(fixture.S, 2), 1));
reference = load(fullfile(fileDir, 'greedyReproductionReference.mat'));
B = reference.ecoli.P.Zpos;
options = struct('printLevel', 0, 'solver', 'gurobi', 'lusolSeed', false, ...
    'remainingDirections', 'search', 'sparseBasis', false);
rng(1, 'twister');
[Zpos, ~, status] = greedyExtremeRayBasis(model, options);
tol = 1e-12 * max(1, full(max(abs(B(:)))));
fprintf('TRACE P run: %d rays, %d LP solves, largest difference to the reference %.3g\n', ...
    status.raysFound, status.nLPSolves, full(max(abs(Zpos(:) - B(:)))));
alteredReference = B;
column = find(B(3, :), 1);
alteredReference(3, column) = B(3, column) + 10 * tol;
fprintf('TRACE reference altered in ray 3: %s\n', reproductionTrace(model, options, alteredReference, Zpos));
alteredRun = Zpos;
column = find(Zpos(1, :), 1);
alteredRun(1, column) = Zpos(1, column) + 10 * tol;
fprintf('TRACE run altered in ray 1: %s\n', reproductionTrace(model, options, B, alteredRun));
fprintf('TRACE reference without its last ray: %s\n', reproductionTrace(model, options, B(1:end - 1, :), Zpos));
rng(1, 'twister');
traced = options;
traced.compareSolvers = {'gurobi'};
[tracedZpos, ~, tracedStatus] = greedyExtremeRayBasis(model, traced);
fprintf('TRACE traced rerun equals the plain run: %d\n', isequal(tracedZpos, Zpos));
record = tracedStatus.pairedComparison;
for i = 1:numel(record)
    fprintf('TRACE digest P LP record %d (%d rays held, %s): %s\n', i, record(i).raysAccepted, ...
        record(i).origStat, record(i).objectiveHash);
end
fprintf('TRACE LP parameters not at their default: %s\n', nonDefaultLPParameters());
end

function text = reproductionTrace(model, options, expectedZpos, failedZpos)
% For a failure message of the reproduction: reruns greedyExtremeRayBasis(model, options) with the
% same seed and options.compareSolvers = {'gurobi'}. Its status.pairedComparison holds one record
% per LP of the search (rays held, gurobi status, residual, entries at a bound, accuracy,
% independence, and a digest of the objective: its first 8 entries and its sum) and the search is
% unchanged, each LP being solved once. Reports the first ray of failedZpos that differs from
% expectedZpos beyond the tolerance of sameBasisUpToRounding (the common height + 1 when the
% common rays agree), the records of the LPs solved while it was searched for (at most three), the
% digest of the first LP (the first draw of the random stream), that ray as index:value pairs,
% whether the rerun returns failedZpos exactly, and the LP parameters not at their default
% (feature 20261211-155631-fix-three-ci-tests, US5).
rng(1, 'twister');
options.compareSolvers = {'gurobi'};
[tracedZpos, ~, tracedStatus] = greedyExtremeRayBasis(model, options);
record = tracedStatus.pairedComparison;
nCommon = min(size(failedZpos, 1), size(expectedZpos, 1));
tol = 1e-12 * max(1, full(max(abs(expectedZpos(:)))));
firstRay = find(any(abs(failedZpos(1:nCommon, :) - expectedZpos(1:nCommon, :)) > tol, 2), 1);
if isempty(firstRay)
    firstRay = nCommon + 1;
end
atRay = find([record.raysAccepted] == firstRay - 1);
atRay = atRay(1:min(3, end));
lpText = strjoin(arrayfun(@(i) sprintf(['LP record %d: %s, residual %.3g, %d at a bound, ' ...
    'meets target %d, independent %d, objective %s'], i, record(i).origStat, ...
    record(i).residualAbsolute, record(i).atBoundCount, record(i).meetsTarget, ...
    record(i).independentOfBasis, record(i).objectiveHash), atRay, 'UniformOutput', false), '; ');
firstObjective = strjoin({record(1:min(1, end)).objectiveHash}, '');
[~, rayIndex, rayValue] = find(failedZpos(firstRay:min(firstRay, size(failedZpos, 1)), :));
rayText = strjoin(arrayfun(@(j, v) sprintf('%d:%.6g', j, v), rayIndex(:)', full(rayValue(:))', ...
    'UniformOutput', false), ' ');
verdicts = {'does not reproduce', 'reproduces'};
text = sprintf(['first ray that differs %d; LP records with %d rays held (%d): %s; first LP ' ...
    'objective %s; ray %d of this run %s; the traced rerun %s this run''s basis; LP parameters ' ...
    'not at their default: %s'], firstRay, firstRay - 1, numel(atRay), lpText, firstObjective, ...
    firstRay, rayText, verdicts{1 + isequal(tracedZpos, failedZpos)}, nonDefaultLPParameters());
end

function text = nonDefaultLPParameters()
% The LP parameters whose global value differs from their default, as 'name = value', or 'none':
% a value left by an earlier test of the session shows here (US5).
names = getCobraSolverParamsOptionsForType('LP');
current = cell(size(names));
defaults = cell(size(names));
[current{:}] = getCobraSolverParams('LP', names);
[defaults{:}] = getCobraSolverParams('LP', names, 'default');
changed = find(~cellfun(@isequaln, current, defaults));
text = strjoin(arrayfun(@(i) sprintf('%s = %s', names{i}, parameterValue(current{i})), changed, ...
    'UniformOutput', false), ', ');
if isempty(text)
    text = 'none';
end
end

function text = parameterValue(value)
% A parameter value as text: characters as they are, a numeric or logical scalar with %g, anything
% else as its class and size (US5).
if ischar(value)
    text = value;
elseif (isnumeric(value) || islogical(value)) && isscalar(value)
    text = sprintf('%g', value);
else
    text = sprintf('%s %s', class(value), mat2str(size(value)));
end
end
