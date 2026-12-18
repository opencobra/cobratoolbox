function model = buildLoopModel()
% Loop model of PR opencobra#2742: exchanges EX_A, EX_D; path R1: A -> D; closed loop A -> B -> C -> A.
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
model.metFormulas = repmat({'C6H12O6'}, 4, 1);  % isomers, so every internal reaction is mass balanced
model.SIntRxnBool = ismember(model.rxns, {'R1','LOOP1','LOOP2','LOOP3'});
end
