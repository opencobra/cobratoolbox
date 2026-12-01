function model = protoConvert(model, modelID, format)
% prototype: BiGG 2026 SBML read -> old layout ('mat' or 'sbml')
prefix = ['__' modelID '__'];
model.rxns = strrep(model.rxns, prefix, '');
[tok] = regexp(model.mets, '^(.*)\[([^\]]+)\]$', 'tokens', 'once');
base = cellfun(@(t) strrep(t{1}, prefix, ''), tok, 'UniformOutput', false);
comp = cellfun(@(t) t{2}, tok, 'UniformOutput', false);
noSuffix = ~cellfun(@(b, c) endsWith(b, ['_' c]), base, comp);
base(noSuffix) = strcat(base(noSuffix), '_', comp(noSuffix));
if strcmp(format, 'mat')
    model.mets = base;
else
    model.mets = cellfun(@(b, c) [b(1:end-numel(c)-1) '[' c ']'], base, comp, 'UniformOutput', false);
    if isfield(model, 'geneNames'), model.geneNames = regexprep(model.geneNames, '^G_', ''); end
end
assert(numel(unique(model.rxns)) == numel(model.rxns) && numel(unique(model.mets)) == numel(model.mets), 'collision');
if strcmp(format, 'mat')
    model = creategrRulesField(model);
    model = buildRxnGeneMat(model);
    keep = {'S','b','c','csense','description','genes','grRules','lb','metCharges','metFormulas','metNames','mets','modelID','osenseStr','rules','rxnGeneMat','rxnNames','rxns','subSystems','ub'};
    model = rmfield(model, setdiff(fieldnames(model), keep));
    model = orderfields(model);
    model.description = [modelID '.mat'];
end
end
