function layoutReport(model, label)
% print field, class, size and the first IDs of a model, one RESULT line per field
f = sort(fieldnames(model));
for i = 1:numel(f)
    v = model.(f{i});
    extra = '';
    if iscell(v) && ~isempty(v), extra = sprintf(' elem=%s', class(v{1})); if ischar(v{1}), extra = [extra ' first=' v{1}]; elseif iscell(v{1}) && ~isempty(v{1}), extra = [extra ' inner=' class(v{1}{1})]; end, end
    if ischar(v), vv = v(:)'; extra = [' value=' vv(1:min(end,60))]; end
    fprintf('RESULT %s | %s | %s | %s%s\n', label, f{i}, class(v), mat2str(size(v)), extra);
end
end
