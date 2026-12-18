function out = analyseDenseRows(modelName, printLevel)
% Tests H1 (element vectors force the dense conservation vectors) and H2 (the
% elimination order leaves hubs unpivoted) on the LUSOL conservation basis of an
% internal network (spec FR-004 to FR-009; research R3 to R5).
%
% USAGE:
%    out = analyseDenseRows(modelName, printLevel)
%
% INPUT:
%    modelName:   'ecoli' or 'dopa'
%
% OPTIONAL INPUT:
%    printLevel:  0 silent, 1 (default) RESULT lines, 2 also per-column detail
%
% OUTPUT:
%    out:  structure with the basis, supports, dense columns, span distances,
%          unpivoted metabolites, degrees, L row supports, the TRP comparison and
%          the H1 and H2 verdicts
%
% NOTE:
%    Basis Z = getNullSpace(N', 0); the same factorisation, nullSpaceOperator(N', 1, 0),
%    gives the unpivoted metabolites p(rank+1:m), column j of Z belonging to p(rank+j).
%    Support of z: |z_i| > 1e-12 max|z|. Dense: support > 0.1 m. Distance of e to a span
%    B: ||e - Q Q'e|| / ||e|| with Q = orth(B). Feature 20261218-071016-dense-conservation-rows.

if ~exist('printLevel', 'var') || isempty(printLevel)
    printLevel = 1;
end
supportCutoff = 1e-12;
denseFraction = 0.1;
spanTol = 1e-8;

timer = tic;
net = loadInternalNetwork(modelName, printLevel);
ev = elementVectors(net, printLevel);
N = net.N;
m = size(N, 1);

%% Part 1 (H1): basis, supports, dense columns, spans
[Z, rankNt, basisResidual] = getNullSpace(N', 0);
nullS = nullSpaceOperator(N', 1, 0);
rankN = nullS.rank;
ZOperator = nullSpaceOperatorApply(nullS, speye(m - rankN));
if rankN ~= rankNt || ~isequal(size(Z), size(ZOperator)) || ...
        full(max(abs(Z(:) - ZOperator(:)))) > 1e-12 * full(max(abs(Z(:))))
    error('analyseDenseRows:factorisation', ['getNullSpace and nullSpaceOperator(N'', 1, 0) ' ...
        'disagree (rank %d vs %d); the column-to-metabolite mapping would not hold.'], rankNt, rankN)
end
d = size(Z, 2);
support = columnSupport(Z, supportCutoff);
denseBool = support > denseFraction * m;
nDense = nnz(denseBool);

conservedE = ev.E(:, ev.isConserved);
rE = rank(conservedE);
QDense = orth(full(Z(:, denseBool)));
QAll = orth(full(Z));
nVec = numel(ev.names);
distToDense = nan(1, nVec);
distToAll = nan(1, nVec);
for j = 1:nVec
    e = ev.E(:, j);
    if any(e)
        distToDense(j) = spanDistance(e, QDense);
        distToAll(j) = spanDistance(e, QAll);
    end
end
denseIndex = find(denseBool);
outsideElements = nan(1, nDense);
if rE > 0
    QElements = orth(conservedE);
    for k = 1:nDense
        outsideElements(k) = spanDistance(full(Z(:, denseIndex(k))), QElements);
    end
end

conservedDist = distToDense(ev.isConserved);
if rE == 0
    verdictH1 = 'not testable';
elseif any(conservedDist > spanTol)
    verdictH1 = 'refuted';
elseif nDense <= rE
    verdictH1 = 'confirmed';
else
    verdictH1 = 'partly confirmed';
end

%% Part 2 (H2): unpivoted metabolites, degrees, L rows, second pivoting rule
p = nullS.p(:);
unpivoted = p(rankN + 1:m);
degree = full(sum(N ~= 0, 2));
degreePercentile = arrayfun(@(i) 100 * mean(degree < degree(i)), (1:m)');
columnDegree = degree(unpivoted);
rho = spearmanRho(support(:), columnDegree(:));
densePercentile = degreePercentile(unpivoted(denseBool));
denseBelowMedian = nnz(columnDegree(denseBool) < median(degree));

L = nullS.L;
LRowSupport = full(sum(L ~= 0, 2));
unpivotedRows = rankN + 1:m;
pivotedRows = 1:rankN;

hubNames = {'h', 'h2o', 'atp', 'adp', 'nad', 'nadh', 'pi', 'co2'};
baseName = regexprep(net.mets, '\[.*\]$', '');
hubBool = ismember(baseName, hubNames);
nHubs = nnz(hubBool);
nHubsUnpivoted = nnz(hubBool(unpivoted));

nullSTRP = nullSpaceOperator(N', 1, 0, struct('pivot', 'TRP', 'Ltol1', 1.5));
ZTRP = nullSpaceOperatorApply(nullSTRP, speye(m - nullSTRP.rank));
residualTRP = full(max(max(abs(N' * ZTRP), [], 1) ./ max(abs(ZTRP), [], 1)));
supportTRP = columnSupport(ZTRP, supportCutoff);
denseTRPBool = supportTRP > denseFraction * m;
nDenseTRP = nnz(denseTRPBool);
denseTotal = sum(support(denseBool));
denseTotalTRP = sum(supportTRP(denseTRPBool));
orderMatters = abs(nDenseTRP - nDense) > 0.1 * max(nDense, 1) || ...
    abs(denseTotalTRP - denseTotal) > 0.1 * max(denseTotal, 1);

if nDense > 0 && all(densePercentile >= 95) && rho >= 0.5
    verdictH2 = 'confirmed';
elseif rho <= 0 || (nDense > 0 && denseBelowMedian > nDense / 2)
    verdictH2 = 'refuted';
elseif nDense == 0
    verdictH2 = 'not testable';
else
    verdictH2 = 'partly confirmed';
end
elapsed = toc(timer);

%% Output
out = struct('net', net, 'ev', ev, 'Z', Z, 'basisResidual', basisResidual, 'rank', rankN, ...
    'support', support, 'denseBool', denseBool, 'distToDense', distToDense, ...
    'distToAll', distToAll, 'outsideElements', outsideElements, 'rE', rE, ...
    'verdictH1', verdictH1, 'unpivoted', unpivoted, 'degree', degree, 'rho', rho, ...
    'densePercentile', densePercentile, 'LRowSupport', LRowSupport, ...
    'supportTRP', supportTRP, 'residualTRP', residualTRP, 'orderMatters', orderMatters, ...
    'verdictH2', verdictH2, 'elapsed', elapsed);

if printLevel > 0
    name = modelName;
    fprintf('RESULT basis %s rank %d nullity %d residual %.2e dense %d (support > %d)\n', ...
        name, rankN, d, basisResidual, nDense, floor(denseFraction * m));
    fprintf('RESULT supports %s sorted %s\n', name, mat2str(sort(support, 'descend')));
    for j = 1:nVec
        fprintf('RESULT span %s %s conserved %d support %d distToDense %.2e distToAll %.2e\n', ...
            name, ev.names{j}, ev.isConserved(j), ev.support(j), distToDense(j), distToAll(j));
    end
    fprintf('RESULT denseOutsideElements %s %s\n', name, mat2str(outsideElements, 3));
    fprintf('RESULT H1 %s %s nDense %d rE %d maxDistConservedToDense %.2e\n', name, ...
        verdictH1, nDense, rE, max([conservedDist, NaN]));
    for k = 1:nDense
        i = unpivoted(denseIndex(k));
        fprintf('RESULT denseColumn %s support %d unpivoted %s degree %d percentile %.1f\n', ...
            name, support(denseIndex(k)), net.mets{i}, degree(i), degreePercentile(i));
    end
    fprintf('RESULT hubs %s namedHubs %d unpivoted %d of %d unpivoted metabolites\n', name, ...
        nHubs, nHubsUnpivoted, numel(unpivoted));
    fprintf('RESULT Lrows %s unpivoted median %g max %d | pivoted median %g max %d\n', name, ...
        median(LRowSupport(unpivotedRows)), max([LRowSupport(unpivotedRows); 0]), ...
        median(LRowSupport(pivotedRows)), max([LRowSupport(pivotedRows); 0]));
    fprintf('RESULT TRP %s rank %d residual %.2e dense %d denseTotal %d (TPP %d) orderMatters %d sorted %s\n', ...
        name, nullSTRP.rank, residualTRP, nDenseTRP, denseTotalTRP, denseTotal, orderMatters, ...
        mat2str(sort(supportTRP, 'descend')));
    fprintf('RESULT H2 %s %s rho %.3f denseHubPercentiles %s denseBelowMedian %d TRPdense %d\n', ...
        name, verdictH2, rho, mat2str(densePercentile', 3), denseBelowMedian, nDenseTRP);
    fprintf('RESULT time %s %.1f s\n', name, elapsed);
end
if printLevel > 1
    for j = 1:d
        i = unpivoted(j);
        fprintf('  column %3d support %5d unpivoted %-20s degree %4d percentile %5.1f\n', ...
            j, support(j), net.mets{i}, degree(i), degreePercentile(i));
    end
end
end

function support = columnSupport(Z, cutoff)
% support of each column of Z, relative to the column's largest magnitude
d = size(Z, 2);
support = zeros(1, d);
for j = 1:d
    z = abs(full(Z(:, j)));
    support(j) = nnz(z > cutoff * max(z));
end
end

function distance = spanDistance(v, Q)
% relative least-squares distance of v from the span of the orthonormal columns of Q
v = full(v);
if isempty(Q)
    distance = 1;
else
    distance = norm(v - Q * (Q' * v)) / norm(v);
end
end

function rho = spearmanRho(x, y)
% Spearman rank correlation with tied ranks averaged, in base MATLAB
rx = tiedRank(x);
ry = tiedRank(y);
rx = rx - mean(rx);
ry = ry - mean(ry);
denominator = sqrt(sum(rx .^ 2) * sum(ry .^ 2));
if denominator == 0
    rho = NaN;
else
    rho = sum(rx .* ry) / denominator;
end
end

function r = tiedRank(x)
% ranks 1..n with ties given their average rank
[sortedValues, order] = sort(x(:));
n = numel(x);
r = zeros(n, 1);
i = 1;
while i <= n
    j = i;
    while j < n && sortedValues(j + 1) == sortedValues(i)
        j = j + 1;
    end
    r(order(i:j)) = (i + j) / 2;
    i = j + 1;
end
end
