function compareTest4HumanFctExt(baselineDir)
% Runs test4HumanFctExt on the crafted model of testTest4HumanFctExt with the changed code and
% with develop's (baselineDir first on the path), and prints the results that differ (feature
% 20261130-122828-duplicate-rxn-ids, T018).
%
% USAGE:
%
%    compareTest4HumanFctExt(baselineDir)
%
solverPkgs.LP = {'gurobi'};
changeCobraSolver(solverPkgs.LP{1}, 'LP', 0);
fbaTol = 1e-6; % the objective values are bounds of the LP, so the feasibility tolerance applies

functionLines = strsplit(fileread(which('test4HumanFctExt')), newline);
functionCode = strjoin(functionLines(~startsWith(strtrim(functionLines), '%')), newline);
rxnPatterns = {'ismember\(model(?:Ori)?\.rxns,''([^'']+)''\)', 'changeObjective\(model,''([^'']+)''', ...
               'changeRxnBounds\(model,''([^'']+)''', 'strcmp\(''([^'']+)'',model\.rxns\)'};
namedRxns = {};
for i = 1:numel(rxnPatterns)
    tokens = regexp(functionCode, rxnPatterns{i}, 'tokens');
    namedRxns = [namedRxns, [tokens{:}]];
end
tokens = regexp(functionCode, '(?:RPMI_composition|mediumCompounds|ions)\s*=\s*\{([^}]*)\}', 'tokens');
tokens = regexp(strjoin([tokens{:}], ','), '''([^'']+)''', 'tokens');
namedRxns = [namedRxns, [tokens{:}]];
tokens = regexp(functionCode, 'addSinkReactions\(model,\{([^}]*)\}', 'tokens');
tokens = regexp(strjoin([tokens{:}], ','), '''([^'']+)''', 'tokens');
namedMets = [tokens{:}];
tokens = regexp(functionCode, 'addDemandReaction\(model,''([^'']+)''', 'tokens');
namedMets = unique([namedMets, [tokens{:}]]');
% the sinks of these metabolites are added by the function itself
namedRxns = setdiff(unique(namedRxns'), strcat('sink_', namedMets));

% every metabolite has a free source, so that a sink added by the function can carry flux
% Three tests have no branch for a missing objective reaction (see the known defects), so that their
% reactions are in every crafted model.
requiredRxns = {'ABTArm'; 'DPCOAK'; 'METAT'};
namedRxns = setdiff(namedRxns, requiredRxns);
nNamedMets = numel(namedMets);
modelNoNamedRxn = struct();
modelNoNamedRxn.mets = namedMets;
modelNoNamedRxn.metNames = namedMets;
modelNoNamedRxn.rxns = strcat('free_', cellstr(num2str((1:nNamedMets)', '%d')));
modelNoNamedRxn.rxnNames = modelNoNamedRxn.rxns;
modelNoNamedRxn.S = speye(nNamedMets);
modelNoNamedRxn.lb = -1000 * ones(nNamedMets, 1);
modelNoNamedRxn.ub = 1000 * ones(nNamedMets, 1);
modelNoNamedRxn.c = zeros(nNamedMets, 1);
modelNoNamedRxn.b = zeros(nNamedMets, 1);
modelNoNamedRxn.csense = repmat('E', nNamedMets, 1);
modelNoNamedRxn.osenseStr = 'max';
modelNoNamedRxn = addFreeRxns(modelNoNamedRxn, requiredRxns, -1000, 1000);

% the named reactions have no stoichiometry: each is free within its own bounds
modelAllRxns = addFreeRxns(modelNoNamedRxn, namedRxns, -1000, 1000);
[solNew, names] = test4HumanFctExt(modelAllRxns, 'all', 0);
addpath(baselineDir);
solOld = test4HumanFctExt(modelAllRxns, 'all', 0);
rmpath(baselineDir);
d = find(~(abs(solNew - solOld) < 1e-6 | (isnan(solNew) & isnan(solOld))));
fprintf('PROBE4H changed %d of %d\n', numel(d), numel(solNew));
for k = d'
    fprintf('PROBE4H %d | %s | develop %g | changed %g\n', k, names{k,1}, solOld(k), solNew(k));
end
vals = [100 1000 1100 2000];
for v = vals
    fprintf('PROBE4H count %g: develop %d changed %d\n', v, nnz(abs(solOld - v) < 1e-6), nnz(abs(solNew - v) < 1e-6));
end
fprintf('PROBE4H NaN: develop %d changed %d\n', nnz(isnan(solOld)), nnz(isnan(solNew)));
end
function model = addFreeRxns(model, rxnNames, lowerBound, upperBound)
% Appends reactions without stoichiometry to a crafted model.
nNew = numel(rxnNames);
model.rxns = [model.rxns; rxnNames(:)];
model.rxnNames = [model.rxnNames; rxnNames(:)];
model.S = [model.S, sparse(size(model.S, 1), nNew)];
model.lb = [model.lb; lowerBound * ones(nNew, 1)];
model.ub = [model.ub; upperBound * ones(nNew, 1)];
model.c = [model.c; zeros(nNew, 1)];
end
