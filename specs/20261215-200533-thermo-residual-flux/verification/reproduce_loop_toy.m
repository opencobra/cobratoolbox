% Reproduces the defect: three reactions that can only carry flux around a
% closed loop are reported as thermodynamically flux consistent.
% Run from the root of a COBRA Toolbox checkout, with Gurobi available.
% Expected (correct): LOOP1, LOOP2, LOOP3 have thermo = false; R1 true.
% Observed on develop 6de6983 / e431755: all three are true.
initCobraToolbox(false);
changeCobraSolver('gurobi', 'all', 0);

model = createModel();
model = addMultipleMetabolites(model, {'A[c]','B[c]','C[c]','D[c]'}, ...
    'metFormulas', {'C6H12O6','C6H12O6','C6H12O6','C6H12O6'}, 'metCharges', [0 0 0 0]);
model = addReaction(model, 'EX_A',  'reactionFormula', 'A[c] <=> ',    'printLevel', 0);
model = addReaction(model, 'EX_D',  'reactionFormula', 'D[c] <=> ',    'printLevel', 0);
model = addReaction(model, 'R1',    'reactionFormula', 'A[c] -> D[c]', 'printLevel', 0);
model = addReaction(model, 'LOOP1', 'reactionFormula', 'A[c] -> B[c]', 'printLevel', 0);
model = addReaction(model, 'LOOP2', 'reactionFormula', 'B[c] -> C[c]', 'printLevel', 0);
model = addReaction(model, 'LOOP3', 'reactionFormula', 'C[c] -> A[c]', 'printLevel', 0);
model.lb(:) = -1000; model.ub(:) = 1000;
model.lb(ismember(model.rxns, {'R1','LOOP1','LOOP2','LOOP3'})) = 0;
model.modelID = 'loopToy';

rng(1);
r = checkModelProperties(model, 0);
disp(table(r.rxns, r.SIntRxnBool, r.SConsistentRxnBool, r.fluxConsistentRxnBool, ...
    r.thermoFluxConsistentRxnBool, r.thermoFwdFluxConsistentRxnBool, r.thermoRevFluxConsistentRxnBool, ...
    'VariableNames', {'rxn','internal','stoich','flux','thermo','thermoFwd','thermoRev'}))
