function finalCheck(archiveFolder)
% T014: loads four models with the final loadBiGGModel and compares them with the old downloads:
% the distributed iJO1366.mat and iIT341.xml, and the archived e_coli_core.mat and iJR904.mat in
% archiveFolder (Internet Archive copies, see quickstart.md; not committed). Prints RESULT lines.
global CBTDIR
cd([CBTDIR filesep 'test' filesep 'models']);
cases = {'e_coli_core', 'mat', [archiveFolder filesep 'e_coli_core.mat']; ...
         'iJR904', 'mat', [archiveFolder filesep 'iJR904.mat']; ...
         'iJO1366', 'mat', 'iJO1366.mat'; ...
         'iIT341', 'sbml', 'iIT341.xml'};
for k = 1:size(cases, 1)
    [id, format, reference] = cases{k, :};
    if contains(reference, filesep)
        old = readCbModel(reference);
    else
        old = getDistributedModel(reference);
    end
    lastwarn('');
    new = loadBiGGModel(id, format);
    [warnMessage, warnID] = lastwarn();
    sameFields = isequal(fieldnames(new), fieldnames(old));
    sameClasses = all(cellfun(@(f) isfield(new, f) && strcmp(class(new.(f)), class(old.(f))) ...
        && issparse(new.(f)) == issparse(old.(f)), fieldnames(old)));
    prefixLeft = any(contains([new.rxns; new.mets], ['__' id '__']));
    idsUnique = numel(unique(new.rxns)) == numel(new.rxns) && numel(unique(new.mets)) == numel(new.mets);
    fprintf('RESULT %s (%s): fields same order %d, classes %d, prefix left %d, IDs unique %d\n', ...
        id, format, sameFields, sameClasses, prefixLeft, idsUnique);
    fprintf('RESULT %s: rxns %d/%d, mets %d/%d, genes %d/%d (new/old); IDs also in the old model: rxns %d, mets %d\n', id, ...
        numel(new.rxns), numel(old.rxns), numel(new.mets), numel(old.mets), numel(new.genes), numel(old.genes), ...
        nnz(ismember(new.rxns, old.rxns)), nnz(ismember(new.mets, old.mets)));
    if strcmp(warnID, 'COBRA:loadBiGGModel:renamedIDs')
        fprintf('RESULT %s: renamed: %s\n', id, regexprep(warnMessage, '.*BiGG ID: ', ''));
    end
    for sense = {'max', 'min'}
        a = optimizeCbModel(old, sense{1});
        b = optimizeCbModel(new, sense{1});
        fprintf('RESULT %s FBA %s: old %.12g, new %.12g, difference %.3g\n', id, sense{1}, a.f, b.f, abs(a.f - b.f));
    end
end
end
