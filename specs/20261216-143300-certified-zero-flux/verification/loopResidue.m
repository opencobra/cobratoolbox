% How much loop flux does cycleFreeFlux leave, as a function of the loop flux it is given?
% Loop model of PR #2742: EX_A, EX_D exchanges, path R1: A -> D, loop A -> B -> C -> A.
model = createModel();
model = addMultipleMetabolites(model, {'A[c]','B[c]','C[c]','D[c]'});
model = addReaction(model, 'EX_A',  'reactionFormula', 'A[c] <=> ',    'printLevel', 0);
model = addReaction(model, 'EX_D',  'reactionFormula', 'D[c] <=> ',    'printLevel', 0);
model = addReaction(model, 'R1',    'reactionFormula', 'A[c] -> D[c]', 'printLevel', 0);
model = addReaction(model, 'LOOP1', 'reactionFormula', 'A[c] -> B[c]', 'printLevel', 0);
model = addReaction(model, 'LOOP2', 'reactionFormula', 'B[c] -> C[c]', 'printLevel', 0);
model = addReaction(model, 'LOOP3', 'reactionFormula', 'C[c] -> A[c]', 'printLevel', 0);
model.lb(:) = -1000; model.ub(:) = 1000;
model.lb(ismember(model.rxns, {'R1','LOOP1','LOOP2','LOOP3'})) = 0;
model.SIntRxnBool = ismember(model.rxns, {'R1','LOOP1','LOOP2','LOOP3'});
SCons = model.SIntRxnBool;
fprintf('feasTol %g\n', getCobraSolverParams('LP', 'feasTol'));
fprintf('%-12s %10s | %12s %12s %12s\n', 'approach', 'loop in', 'loop out', 'R1 out', '|Sv|inf');
for approach = {'regularised', 'lp'}
    for L = [0 1e-8 1e-6 1e-4 1e-3 5e-3 1e-2 1 100]
        v0 = [-1; 1; 1; L; L; L];
        p = struct('approach', approach{1}, 'printLevel', 0);
        try
            v = cycleFreeFlux(v0, zeros(6, 1), model, SCons, p);
            fprintf('%-12s %10.0e | %12.3e %12.6f %12.2e\n', approach{1}, L, max(abs(v(4:6))), v(3), norm(model.S*v, inf));
        catch ME
            fprintf('%-12s %10.0e | ERROR %s (%s:%d)\n', approach{1}, L, ME.message, ME.stack(1).name, ME.stack(1).line);
        end
    end
end
