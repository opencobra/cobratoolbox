function out = elementSeedGreedy(modelName, printLevel)
% Seeds the non-negative greedy conservation basis with the conserved element
% vectors and compares it with the default greedy basis (spec User Story 4, FR-012,
% SC-006; research R8).
%
% USAGE:
%    out = elementSeedGreedy(modelName, printLevel)
%
% INPUT:
%    modelName:   'ecoli' or 'dopa'
%
% OPTIONAL INPUT:
%    printLevel:  0 silent, 1 (default) RESULT lines
%
% OUTPUT:
%    out:  structure with the kept and dropped elements and, per run (seeds 1-3,
%          without and with the element seed): rays, nonzeros, element rows and
%          their nonzeros, largest row support, dense rows, time and residual
%
% NOTE:
%    greedyExtremeRayBasis is called in left mode on N with default parameters, and
%    with param.initialBasis = E' (one element vector per row). The element vectors
%    are those of elementVectors(net, 0, true): every chemical element except R and
%    X, research R2 exclusions, kept if conserved (residual <= 1e-9) and nonzero.
%    Feature 20261218-071016-dense-conservation-rows.

if ~exist('printLevel', 'var') || isempty(printLevel)
    printLevel = 1;
end
seeds = 1:3;
denseFraction = 0.1;

net = loadInternalNetwork(modelName, 0);
ev = elementVectors(net, 0, true);
N = net.N;
[m, n] = size(N);
keptBool = ev.isConserved;
E = ev.E(:, keptBool);
keptNames = ev.names(keptBool);
droppedIndex = find(~keptBool);
droppedText = strjoin(arrayfun(@(j) sprintf('%s:%d', ev.names{j}, ev.nUnbalancedFull(j)), ...
    droppedIndex, 'UniformOutput', false), ' ');
if printLevel > 0
    fprintf('RESULT seedElements %s kept %s rank %d dropped %s excludedMets %d\n', modelName, ...
        strjoin(keptNames, ' '), rank(E), droppedText, nnz(ev.excludedBool));
end

nModel = struct('S', N, 'mets', {net.mets}, 'rxns', {net.rxns}, 'lb', net.lb, 'ub', net.ub, ...
    'c', zeros(n, 1), 'b', zeros(m, 1), 'SConsistentRxnBool', true(n, 1));
runs = struct('seed', {}, 'elementSeed', {}, 'nRays', {}, 'nnzTotal', {}, ...
    'nElementRows', {}, 'nnzElementRows', {}, 'maxRowSupport', {}, 'nDenseRows', {}, ...
    'time', {}, 'residual', {});
for elementSeed = [false true]
    for seed = seeds
        rng(seed);
        param = struct('printLevel', 0, 'leftRight', 'left');
        if elementSeed
            param.initialBasis = E';
        end
        timer = tic;
        [Zpos, ~, status] = greedyExtremeRayBasis(nModel, param);
        elapsed = toc(timer);
        Zpos = full(Zpos);
        rowSupport = sum(Zpos ~= 0, 2);
        if elementSeed
            nElementRows = status.initialBasisKept;
        else
            nElementRows = 0;
        end
        residual = max(max(abs(Zpos * N))) / max(abs(Zpos(:)));
        run = struct('seed', seed, 'elementSeed', elementSeed, 'nRays', size(Zpos, 1), ...
            'nnzTotal', nnz(Zpos), 'nElementRows', nElementRows, ...
            'nnzElementRows', nnz(Zpos(1:nElementRows, :)), 'maxRowSupport', max(rowSupport), ...
            'nDenseRows', nnz(rowSupport > denseFraction * m), 'time', elapsed, 'residual', residual);
        runs(end + 1) = run; %#ok<AGROW>
        if run.nRays < net.nullity || residual > 1e-9
            warning('elementSeedGreedy:incomplete', ['%s seed %d elementSeed %d: %d rays of %d, ' ...
                'residual %.2e; outcome %s.'], modelName, seed, elementSeed, run.nRays, ...
                net.nullity, residual, status.outcome);
        end
        if printLevel > 0
            fprintf(['RESULT seed %s seed %d elementSeed %d rays %d/%d nnz %d elementRows %d ' ...
                'elementNnz %d maxRow %d denseRows %d time %.1f s residual %.2e\n'], modelName, ...
                seed, elementSeed, run.nRays, net.nullity, run.nnzTotal, run.nElementRows, ...
                run.nnzElementRows, run.maxRowSupport, run.nDenseRows, elapsed, residual);
        end
    end
end

defaultNnz = [runs(~[runs.elementSeed]).nnzTotal];
seededNnz = [runs([runs.elementSeed]).nnzTotal];
change = 100 * (median(seededNnz) - median(defaultNnz)) / median(defaultNnz);
sparserText = 'no';
if max(seededNnz) < min(defaultNnz)
    sparserText = 'yes';
end
if printLevel > 0
    fprintf('RESULT seedSummary %s defaultNnz %d-%d seededNnz %d-%d change %+.1f%% sparser %s\n', ...
        modelName, min(defaultNnz), max(defaultNnz), min(seededNnz), max(seededNnz), change, sparserText);
end
out = struct('model', modelName, 'kept', {keptNames}, 'dropped', droppedText, 'runs', runs, ...
    'changePercent', change, 'sparser', sparserText);
end
