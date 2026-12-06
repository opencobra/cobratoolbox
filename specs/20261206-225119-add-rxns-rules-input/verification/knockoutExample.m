function knockoutExample(baselineFolder)
% Research R2 (T003): a reaction added with a rules input, then a knock-out of its gene. With
% baselineFolder, the base branch's addMultipleReactions is first on the path. Prints RESULT lines.
if nargin > 0 && ~isempty(baselineFolder)
    addpath(baselineFolder, '-begin');
    rehash;
end
fprintf('RESULT addMultipleReactions: %s\n', regexprep(which('addMultipleReactions'), '.*[\\/](src[\\/]|)', ''));
% R1: a -> b, catalysed by g1; N1 (also a -> b) is added with the rule x(1), so g1 catalyses it too
model = createModel({'EX_a', 'R1', 'EX_b'}, {'', '', ''}, {' -> a[c]', 'a[c] -> b[c]', 'b[c] -> '}, ...
    'grRuleList', {'', 'g1', ''}, 'printLevel', 0);
model = buildRxnGeneMat(model);
model = addMultipleReactions(model, {'N1'}, {'a[c]', 'b[c]'}, [-1; 1], 'rules', {'x(1)'}, 'printLevel', 0);
model = changeObjective(model, 'EX_b');
fprintf('RESULT N1: rule %s, grRule [%s], rxnGeneMat row %s\n', model.rules{end}, model.grRules{end}, ...
    mat2str(full(model.rxnGeneMat(end, :))));
[koModel, ~, constrRxns] = deleteModelGenes(model, 'g1');
fprintf('RESULT knock-out of g1 constrains: %s\n', strjoin(constrRxns', ', '));
wildType = optimizeCbModel(model);
knockedOut = optimizeCbModel(koModel);
fprintf('RESULT FBA maximum of EX_b: wild type %g, g1 knocked out %g\n', wildType.f, knockedOut.f);
end
