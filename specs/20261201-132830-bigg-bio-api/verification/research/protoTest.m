function protoTest(S, R)
cd([R filesep 'test' filesep 'models']);
oldMat = getDistributedModel('iJO1366.mat');
for m = {'iJO1366','e_coli_core','iJR904','iIT341'}
    try
        n = protoConvert(readCbModel([S '/new/' m{1} '.biggr.xml']), m{1}, 'mat');
        fo = fieldnames(oldMat); fn = fieldnames(n);
        sameFields = isempty(setxor(fo, fn));
        sameClass = all(cellfun(@(f) strcmp(class(oldMat.(f)), class(n.(f))) && issparse(oldMat.(f)) == issparse(n.(f)), fo));
        badClass = fo(~cellfun(@(f) strcmp(class(oldMat.(f)), class(n.(f))) && issparse(oldMat.(f)) == issparse(n.(f)), fo));
        prefixLeft = any(contains([n.rxns; n.mets], ['__' m{1} '__']));
        fprintf('RESULT mat %s: fields same %d, classes same %d %s, prefix left %d, mets %s %s, rxns %s, grRules %s, rxnGeneMat %s nnz %d, description %s\n', m{1}, sameFields, sameClass, strjoin(badClass', ','), prefixLeft, n.mets{1}, n.mets{end}, n.rxns{1}, n.grRules{find(~cellfun(@isempty, n.grRules), 1)}, mat2str(size(n.rxnGeneMat)), nnz(n.rxnGeneMat), n.description);
        s = optimizeCbModel(n); fprintf('RESULT mat %s FBA %.12g\n', m{1}, s.f);
    catch e
        fprintf('RESULT mat %s ERROR %s\n', m{1}, e.message);
    end
end
oldXml = getDistributedModel('iIT341.xml');
n = protoConvert(readCbModel([S '/new/iIT341.biggr.xml']), 'iIT341', 'sbml');
fprintf('RESULT sbml iIT341: mets %s %s (old %s), rxns %s, geneNames %s, ex %s\n', n.mets{1}, n.mets{end}, oldXml.mets{1}, n.rxns{1}, n.geneNames{1}, strjoin(n.rxns(find(startsWith(n.rxns, 'EX_'), 2))', ' '));
fprintf('RESULT sbml iIT341 mets matched to old: %d/%d, rxns matched %d/%d\n', nnz(ismember(oldXml.mets, n.mets)), numel(oldXml.mets), nnz(ismember(oldXml.rxns, n.rxns)), numel(oldXml.rxns));
om = load(which('iJO1366.mat')); fn = fieldnames(om); fprintf('RESULT iJO1366.mat variable: %s\n', strjoin(fn', ','));
fprintf('RESULT oldMat rxnGeneMat sparse %d; oldMat subSystems elem %s\n', issparse(oldMat.rxnGeneMat), class(oldMat.subSystems{1}));
end
