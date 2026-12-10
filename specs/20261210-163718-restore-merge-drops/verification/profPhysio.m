% Statement coverage of physiologicalConstraintsHMDBbased with the profiler, the method of feature
% 20261208-133922-blocker-batch-a (the coverage plugin reports no executable lines for this file).
% Run in a fresh session after initCobraToolbox: run('<this file>')
src = which('physiologicalConstraintsHMDBbased');
profile clear
profile on
res = runScriptFile(which('testPhysiologicalConstraintsHMDBbased'));
profile off
fprintf('RESULT prof test status %s\n', res.status);
p = profile('info');
k = find(strcmp({p.FunctionTable.FileName}, src) & strcmp({p.FunctionTable.FunctionName}, 'physiologicalConstraintsHMDBbased'));
executed = [];
for q = k(:)'
    executed = union(executed, p.FunctionTable(q).ExecutedLines(:, 1));
end
t = mtree(src, '-file');
kinds = {'EXPR', 'PRINT', 'IF', 'ELSEIF', 'FOR', 'WHILE', 'SWITCH', 'CASE', 'OTHERWISE', ...
    'TRY', 'BREAK', 'CONTINUE', 'RETURN', 'DCALL', 'GLOBAL', 'PERSISTENT'};
stmts = t.mtfind('Kind', kinds);
lines = unique(lineno(stmts));
fprintf('RESULT prof statements %d executed %d\n', numel(lines), numel(intersect(lines, executed)));
fprintf('RESULT prof missing %s\n', mat2str(setdiff(lines, executed)'));
fprintf('RESULT prof executed-not-statement %s\n', mat2str(setdiff(executed, lines)'));
