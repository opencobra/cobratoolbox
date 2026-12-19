function out = denseTailBenchmark(modelName, printLevel, timeLimit)
% Dense-tail benchmark (spec FR-010; research R6): the smallest total support of a
% set of extreme rays of the cone {y >= 0 : N'y = 0} whose span contains every
% conserved non-negative element vector, with a covering lower bound and an
% element-vector upper bound.
%
% USAGE:
%    out = denseTailBenchmark(modelName, printLevel, timeLimit)
%
% INPUT:
%    modelName:   'ecoli' or 'dopa'
%
% OPTIONAL INPUTS:
%    printLevel:  0 silent, 1 (default) RESULT lines
%    timeLimit:   seconds for lrs and, separately, for the MILP (default 1800)
%
% OUTPUT:
%    out:  structure with nRays (NaN if enumeration did not finish), raysComplete,
%          exactOverRays (NaN if not computed), chosen ray indices, MILP status,
%          refit residual, M, upperBound, lowerBound, times
%
% NOTE:
%    The MILP optimum is exact over sets of extreme rays, which is an upper bound over
%    all sets of non-negative conservation vectors. Upper bound: total support of the
%    conserved element vectors (themselves non-negative conservation vectors).
%    Lower bound: |union of their supports| (the spanning vectors must cover it).
%    Charge is signed and is not used. Big-M: 10 x the largest coefficient of a
%    minimum-norm least-squares fit of the element vectors on all rays; the chosen
%    rays are refit and the residual reported, so a too-small M shows as an
%    infeasible or worse MILP, never as a false result.
%    Feature 20261218-071016-dense-conservation-rows.

if ~exist('printLevel', 'var') || isempty(printLevel)
    printLevel = 1;
end
if ~exist('timeLimit', 'var') || isempty(timeLimit)
    timeLimit = 1800;
end

featureDir = fileparts(mfilename('fullpath'));
resultsDir = fullfile(featureDir, 'results');
cbtDir = fileparts(which('initCobraToolbox'));
lrsBinary = fullfile(cbtDir, 'binary', 'glnxa64', 'bin', 'lrs', 'lrs');

net = loadInternalNetwork(modelName, 0);
ev = elementVectors(net, 0);
N = net.N;
[m, n] = size(N);
nonNegativeBool = ev.isConserved & all(ev.E >= 0, 1);
E = ev.E(:, nonNegativeBool);
elementNames = ev.names(nonNegativeBool);
out = struct('model', modelName, 'elements', {elementNames}, 'nRays', NaN, ...
    'raysComplete', false, 'exactOverRays', NaN, 'chosen', [], 'milpStatus', 'not run', ...
    'refitResidual', NaN, 'bigM', NaN, 'upperBound', NaN, 'lowerBound', NaN, ...
    'lrsTime', NaN, 'milpTime', NaN);
if ~isempty(E)
    out.upperBound = nnz(E);
    out.lowerBound = nnz(any(E ~= 0, 2));
end

%% extreme rays with lrs (H-representation; equalities N'y = 0 as linearities)
ineFile = fullfile(resultsDir, [modelName '.ine']);
extFile = fullfile(resultsDir, [modelName '.ext']);
fid = fopen(ineFile, 'w');
if fid < 0
    error('denseTailBenchmark:file', 'Cannot write %s.', ineFile)
end
fileCloser = onCleanup(@() closeIfOpen(fid));
fprintf(fid, '%s\nH-representation\nlinearity %d%s\nbegin\n%d %d rational\n', modelName, ...
    n, sprintf(' %d', 1:n), n + m, m + 1);
Nt = N';
for j = 1:n
    fprintf(fid, '0%s\n', rationalRow(full(Nt(j, :))));
end
for i = 1:m
    row = zeros(1, m);
    row(i) = 1;
    fprintf(fid, '0%s\n', sprintf(' %d', row));
end
fprintf(fid, 'end\n');
fclose(fid);
if exist(extFile, 'file')
    delete(extFile);
end
lrsTimer = tic;
[lrsStatus, lrsText] = system(sprintf('timeout %d "%s" "%s" "%s"', timeLimit, lrsBinary, ineFile, extFile));
out.lrsTime = toc(lrsTimer);
if lrsStatus == 0
    R = readRays(extFile, m);
    out.nRays = size(R, 2);
    out.raysComplete = true;
elseif lrsStatus == 124
    warning('denseTailBenchmark:lrsTimeLimit', 'lrs did not finish within %d s on %s: bounds only.', ...
        timeLimit, modelName);
else
    warning('denseTailBenchmark:lrsFailed', 'lrs exited with status %d on %s: %s', lrsStatus, ...
        modelName, strtrim(lrsText));
end

%% MILP over the rays
if out.raysComplete && ~isempty(E)
    R = R ./ max(abs(R), [], 1);                  % scale each ray to max entry 1
    K = size(R, 2);
    k = size(E, 2);
    raySupport = full(sum(R ~= 0, 1))';
    lambdaLS = lsqminnorm(R, E);
    out.bigM = 10 * max(abs(lambdaLS(:)));
    nVar = K + K * k;
    Aeq = kron(speye(k), sparse(R));             % R * lambda_e = e
    Aeq = [sparse(m * k, K), Aeq];
    Abound = [-out.bigM * repmat(speye(K), k, 1), speye(K * k); ...
              -out.bigM * repmat(speye(K), k, 1), -speye(K * k)];
    MILPproblem.A = [Aeq; Abound];
    MILPproblem.b = [E(:); zeros(2 * K * k, 1)];
    MILPproblem.csense = [repmat('E', m * k, 1); repmat('L', 2 * K * k, 1)];
    MILPproblem.c = [raySupport; zeros(K * k, 1)];
    MILPproblem.lb = [zeros(K, 1); -inf(K * k, 1)];
    MILPproblem.ub = [ones(K, 1); inf(K * k, 1)];
    MILPproblem.vartype = [repmat('B', K, 1); repmat('C', K * k, 1)];
    MILPproblem.osense = 1;
    MILPproblem.x0 = [];
    milpTimer = tic;
    solution = solveCobraMILP(MILPproblem, 'feasTol', 1e-9, 'intTol', 1e-9, ...
        'relMipGapTol', 0, 'timeLimit', timeLimit, 'printLevel', 0);
    out.milpTime = toc(milpTimer);
    out.milpStatus = sprintf('stat %d (%s)', solution.stat, string(solution.origStat));
    if solution.stat == 1 && numel(solution.full) == nVar
        chosen = find(solution.full(1:K) > 0.5);
        out.chosen = chosen;
        out.exactOverRays = sum(raySupport(chosen));
        lambdaRefit = R(:, chosen) \ E;
        out.refitResidual = full(max(max(abs(R(:, chosen) * lambdaRefit - E)))) / max(abs(E(:)));
    end
end

if printLevel > 0
    fprintf(['RESULT benchmark %s elements %s nRays %s exactOverRays %s chosenRays %d status %s ' ...
        'refit %.2e bigM %.3g upper %s lower %s lrsTime %.1f s milpTime %.1f s\n'], modelName, ...
        strjoin([elementNames, {''}], ' '), numberText(out.nRays, out.raysComplete, 'incomplete'), ...
        numberText(out.exactOverRays, ~isnan(out.exactOverRays), 'none'), numel(out.chosen), out.milpStatus, ...
        out.refitResidual, out.bigM, numberText(out.upperBound, ~isnan(out.upperBound), 'n/a'), ...
        numberText(out.lowerBound, ~isnan(out.lowerBound), 'n/a'), out.lrsTime, out.milpTime);
    if isempty(E)
        fprintf('RESULT benchmark %s no conserved non-negative element vector: the benchmark has nothing to span\n', ...
            modelName);
    end
end
end

function text = rationalRow(values)
% space-separated exact rationals for lrs
text = '';
for value = values
    if value == round(value)
        text = sprintf('%s %d', text, value);
    else
        [numerator, denominator] = rat(value, 1e-12);
        text = sprintf('%s %d/%d', text, numerator, denominator);
    end
end
end

function R = readRays(extFile, m)
% rays (columns) from an lrs V-representation; vertex rows (leading 1) are skipped
lines = readlines(extFile);
inside = false;
rays = {};
for i = 1:numel(lines)
    line = strtrim(lines(i));
    if line == "begin"
        inside = true;
        continue
    end
    if line == "end"
        break
    end
    if ~inside || startsWith(line, "*") || line == ""
        continue
    end
    tokens = split(line);
    if numel(tokens) ~= m + 1
        continue                                   % the "rows cols rational" header
    end
    values = zeros(m + 1, 1);
    for t = 1:m + 1
        parts = split(tokens(t), "/");
        values(t) = str2double(parts(1));
        if numel(parts) == 2
            values(t) = values(t) / str2double(parts(2));
        end
    end
    if values(1) == 0
        rays{end + 1} = values(2:end); %#ok<AGROW>
    end
end
R = [rays{:}];
if isempty(R)
    R = zeros(m, 0);
end
end

function text = numberText(value, isValid, fallback)
if isValid
    text = sprintf('%g', value);
else
    text = fallback;
end
end

function closeIfOpen(fid)
if fid >= 0 && ~isempty(fopen(fid))
    fclose(fid);
end
end
