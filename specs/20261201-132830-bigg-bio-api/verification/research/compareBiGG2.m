function compareBiGG2(oldFile, newFile, modelID)
old = readCbModel(oldFile); new = readCbModel(newFile);
prefix = ['__' modelID '__'];
nr = strrep(new.rxns, prefix, '');
nm = regexprep(strrep(new.mets, prefix, ''), '\[[^\]]+\]$', '');
fprintf('RESULT %s rxns: only old %d, only new %d; mets: only old %d, only new %d\n', modelID, ...
    numel(setdiff(old.rxns, nr)), numel(setdiff(nr, old.rxns)), numel(setdiff(old.mets, nm)), numel(setdiff(nm, old.mets)));
d = setdiff(old.rxns, nr); fprintf('RESULT  rxns only old: %s\n', strjoin(d(1:min(12,end))', ' '));
d = setdiff(nr, old.rxns); fprintf('RESULT  rxns only new: %s\n', strjoin(d(1:min(12,end))', ' '));
d = setdiff(old.mets, nm); fprintf('RESULT  mets only old: %s\n', strjoin(d(1:min(12,end))', ' '));
d = setdiff(nm, old.mets); fprintf('RESULT  mets only new: %s\n', strjoin(d(1:min(12,end))', ' '));
[~, so] = sort(old.rxns); fprintf('RESULT old rxns ASCII-sorted %d; old mets ASCII-sorted %d\n', isequal(so(:)', 1:numel(so)), issorted(old.mets));
[tf, ir] = ismember(old.rxns, nr); [tm, im] = ismember(old.mets, nm);
fprintf('RESULT matched rxns %d/%d, mets %d/%d\n', nnz(tf), numel(tf), nnz(tm), numel(tm));
r = find(tf); m = find(tm);
fprintf('RESULT on matched: S equal %d (max diff %g), lb %d, ub %d, c %d\n', isequal(full(old.S(m,r)), full(new.S(im(m), ir(r)))), ...
    max(max(abs(full(old.S(m,r)) - full(new.S(im(m), ir(r)))))), isequal(old.lb(r), new.lb(ir(r))), isequal(old.ub(r), new.ub(ir(r))), isequal(old.c(r), new.c(ir(r))));
for f = {'rxnNames','subSystems','grRules'}
    if isfield(new, f{1}), a = old.(f{1})(r); b = new.(f{1})(ir(r)); n = sum(~cellfun(@isequal, a, b)); fprintf('RESULT %s differ %d', f{1}, n); if n, k = find(~cellfun(@isequal, a, b), 1); fprintf(' e.g. %s: [%s] vs [%s]', old.rxns{r(k)}, strjoin(cellstr(a{k}),';'), strjoin(cellstr(b{k}),';')); end, fprintf('\n'); else, fprintf('RESULT %s missing in new\n', f{1}); end
end
for f = {'metNames','metFormulas','metCharges'}
    a = old.(f{1})(m); b = new.(f{1})(im(m));
    if iscell(a), dif = ~cellfun(@isequal, a, b); else, dif = ~(a == b | (isnan(a) & isnan(b))); end
    fprintf('RESULT %s differ %d', f{1}, nnz(dif)); if any(dif), k = find(dif, 1); if iscell(a), fprintf(' e.g. %s: [%s] vs [%s]', old.mets{m(k)}, a{k}, b{k}); else, fprintf(' e.g. %s: %g vs %g', old.mets{m(k)}, a(k), b(k)); end, end, fprintf('\n');
end
fprintf('RESULT genes same set %d\n', isempty(setxor(old.genes, new.genes)));
fprintf('RESULT old description [%s] modelID [%s]; new description [%s] modelID [%s]\n', old.description, old.modelID, new.description, new.modelID);
fprintf('RESULT old b,csense,osenseStr: %d %s %s | new: %d %s %s\n', nnz(old.b), unique(old.csense), old.osenseStr, nnz(new.b), unique(new.csense), new.osenseStr);
end
