function compareBiGG3(oldFile, newFile, modelID)
old = readCbModel(oldFile); new = readCbModel(newFile);
nr = strrep(new.rxns, ['__' modelID '__'], '');
nm = regexprep(strrep(new.mets, ['__' modelID '__'], ''), '\[[^\]]+\]$', '');
[tf, ir] = ismember(old.rxns, nr); [tm, im] = ismember(old.mets, nm); r = find(tf); m = find(tm);
D = full(old.S(m, r)) ~= full(new.S(im(m), ir(r)));
cols = find(any(D, 1));
fprintf('RESULT reactions with a different coefficient: %d of %d matched\n', numel(cols), numel(r));
for k = cols(1:min(4, end))
    rows = find(D(:, k));
    fprintf('RESULT   %s: %s\n', old.rxns{r(k)}, strjoin(arrayfun(@(i) sprintf('%s %g->%g', old.mets{m(i)}, full(old.S(m(i), r(k))), full(new.S(im(m(i)), ir(r(k))))), rows', 'UniformOutput', false), ', '));
end
dl = find(old.lb(r) ~= new.lb(ir(r))); du = find(old.ub(r) ~= new.ub(ir(r)));
fprintf('RESULT lb differ %d, ub differ %d\n', numel(dl), numel(du));
for k = [dl(1:min(3,end)); du(1:min(3,end))]'
    fprintf('RESULT   %s: old [%g %g] new [%g %g]\n', old.rxns{r(k)}, old.lb(r(k)), old.ub(r(k)), new.lb(ir(r(k))), new.ub(ir(r(k))));
end
end
