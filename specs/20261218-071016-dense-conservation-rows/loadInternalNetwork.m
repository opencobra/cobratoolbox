function net = loadInternalNetwork(modelName, printLevel)
% Loads the internal network N of a model, selected by its stoichiometric
% consistency Booleans (spec FR-001, research R1).
%
% USAGE:
%    net = loadInternalNetwork(modelName, printLevel)
%
% INPUT:
%    modelName:   'ecoli' (E. coli core) or 'dopa' (iDopaNeuroC)
%
% OPTIONAL INPUT:
%    printLevel:  0 silent, 1 (default) prints the RESULT line
%
% OUTPUT:
%    net:  structure with fields
%            * .modelName, .N (m x n sparse), .mets, .rxns, .metFormulas,
%            * .metCharges (empty if the model has none), .lb, .ub,
%            * .SConsistentMetBool, .SConsistentRxnBool (over the model),
%            * .nullity (left nullity of N),
%            * .certificate (max|y'N| / max y of an LP certificate y >= 1, N'y = 0,
%              NaN if the LP failed) and .certificateStatus
%
% NOTE:
%    E. coli core has no consistency Booleans: they are computed with
%    findStoichConsistentSubset on the model without the reactions flagged by
%    findSExRxnInd (exchange, demand, sink, biomass). iDopaNeuroC carries them.
%    Feature 20261218-071016-dense-conservation-rows (exploration).

if ~exist('printLevel', 'var') || isempty(printLevel)
    printLevel = 1;
end

cbtDir = fileparts(which('initCobraToolbox'));
switch modelName
    case 'ecoli'
        loaded = load(fullfile(cbtDir, 'test', 'models', 'mat', 'ecoli_core_model.mat'), 'model');
        model = loaded.model;
        model = findSExRxnInd(model, [], 0);
        internalModel = struct('S', model.S(:, model.SIntRxnBool), 'mets', {model.mets}, ...
            'rxns', {model.rxns(model.SIntRxnBool)}, 'lb', model.lb(model.SIntRxnBool), ...
            'ub', model.ub(model.SIntRxnBool), 'c', model.c(model.SIntRxnBool), ...
            'b', zeros(size(model.S, 1), 1), 'metFormulas', {model.metFormulas});
        [metBool, intRxnBool] = findStoichConsistentSubset(internalModel, 0, 0);
        rxnBool = false(size(model.S, 2), 1);
        internalIndex = find(model.SIntRxnBool);
        rxnBool(internalIndex(intRxnBool)) = true;
        model.SConsistentMetBool = metBool;
        model.SConsistentRxnBool = rxnBool;
    case 'dopa'
        loaded = load(fullfile(getenv('HOME'), 'drive', 'sbgCloud', 'projects', ...
            'variationalKinetics', 'data', 'iDopaNeuro', 'iDopaNeuroC.mat'), 'iDopaNeuroC');
        model = loaded.iDopaNeuroC;
    otherwise
        error('loadInternalNetwork:modelName', 'modelName must be ''ecoli'' or ''dopa'', not ''%s''.', modelName)
end

metBool = logical(model.SConsistentMetBool(:));
rxnBool = logical(model.SConsistentRxnBool(:));
net.modelName = modelName;
net.N = sparse(model.S(metBool, rxnBool));
net.mets = model.mets(metBool);
net.rxns = model.rxns(rxnBool);
net.metFormulas = model.metFormulas(metBool);
if isfield(model, 'metCharges')
    net.metCharges = double(model.metCharges(metBool));
else
    net.metCharges = [];
end
net.lb = model.lb(rxnBool);
net.ub = model.ub(rxnBool);
net.SConsistentMetBool = metBool;
net.SConsistentRxnBool = rxnBool;
[m, n] = size(net.N);
net.nullity = m - rank(full(net.N));

% certificate of consistency: y >= 1 with N'y = 0 (minimise sum(y))
LPproblem = struct('A', net.N', 'b', zeros(n, 1), 'c', ones(m, 1), 'lb', ones(m, 1), ...
    'ub', inf(m, 1), 'csense', repmat('E', n, 1), 'osense', 1);
solution = solveCobraLP(LPproblem, 'feasTol', 1e-9, 'printLevel', 0);
net.certificateStatus = solution.stat;
if solution.stat == 1
    y = solution.full;
    net.certificate = full(max(abs(y' * net.N))) / max(y);
else
    net.certificate = NaN;
end

if printLevel > 0
    fprintf('RESULT network %s m %d n %d nullity %d certificate %.2e (LP stat %d)\n', ...
        modelName, m, n, net.nullity, net.certificate, net.certificateStatus);
end
end
