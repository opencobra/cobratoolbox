% The COBRAToolbox: testSpectraCC.m
%
% Purpose:
%     - Verify flux and topological consistency checking with spectraCC across
%       input/output arities, seeded reproducibility, stoichiometric vs topological
%       accumulation networks, anti-parallel reversible rays, linear coupling and
%       extra-variable constraints, forced-negative reversible bounds, flux-mode
%       matrix invariants, error handling, and findFluxConsistentSubset integration.
%
% Function under test:
%     src/reconstruction/modelGeneration/fluxConsistency/SPECTRA/spectraCC.m
%
% Tier (Constitution III-Coverage):
%     Tier 3 - solves LPs on hand-built toy models and ecoli_core_model.
%
% Coverage exemptions:
%     None.
%
% Known defects documented (NOT tested, NOT fixed here):
%     None found.
%
% Authors:
%     - Pavan Kumar S, BioSystems Engineering and control (BiSECt) lab, IIT Madras

global CBTDIR

% save the current path and solver state
currentDir = pwd;
fileDir = fileparts(which('testSpectraCC'));
cd(fileDir);

% declare LP solver requirement
solverPkgs = prepareTest('needsLP', true);

% load distributed E. coli core textbook model (< 100 reactions)
model = getDistributedModel('ecoli_core_model.mat');
modelWithFru = changeRxnBounds(model, 'EX_fru(e)', -100, 'l');

inactives = {'EX_fru(e)', 'EX_fum(e)', 'EX_gln_L(e)', 'EX_mal_L(e)', ...
             'FRUpts2', 'FUMt2_2', 'GLNabc', 'MALt2_2'};
fructoseRelated = {'EX_fru(e)', 'FRUpts2'};
feasCheckTol = 1e-6;

% --- 1. Cross-solver correctness, arities, and flux-mode matrix V invariants ---
for k = 1:length(solverPkgs.LP)
    solverOK = changeCobraSolver(solverPkgs.LP{k}, 'LP', 0);
    assert(logical(solverOK), 'Failed to select LP solver %s', solverPkgs.LP{k});
    fprintf('   Testing spectraCC using %s ... \n', solverPkgs.LP{k});

    % Case 1a: 1 input, 1 output
    ids1 = spectraCC(model);
    assert(numel(ids1) == 87, 'Expected 87 consistent reactions, got %d', numel(ids1));
    assert(isempty(setxor(setdiff(model.rxns, model.rxns(ids1)), inactives)), ...
        'Blocked reaction set mismatch on ecoli_core_model');

    % Case 1b: 2 inputs, 3 outputs (verifying orientation and mode matrix V)
    [ids3, orientation, V] = spectraCC(model, 1e-4);
    assert(isequal(ids1, ids3), '1-input and 2-input calls returned different sets');
    assert(numel(orientation) == numel(model.rxns) && all(ismember(orientation, [-1; 1])), ...
        'Invalid orientation vector');
    assert(size(V, 1) == numel(model.rxns) && size(V, 2) >= 1, 'Invalid V dimensions');
    assert(norm(model.S * V, inf) <= feasCheckTol, 'Flux modes V violate steady state S*V = 0');
    assert(all(all(V >= model.lb - feasCheckTol & V <= model.ub + feasCheckTol)), ...
        'Flux modes V violate reaction bounds');
    assert(all(any(abs(V(ids3, :)) >= 0.99 * 1e-4, 2)), ...
        'Every consistent reaction must achieve detectionCutoff in at least one column of V');

    % Case 1c: opening fructose uptake unblocks EX_fru(e) and FRUpts2
    idsFru = spectraCC(modelWithFru, 1e-4);
    assert(numel(idsFru) == 89, 'Expected 89 consistent reactions with fructose open');
    assert(isempty(setxor(setdiff(modelWithFru.rxns, modelWithFru.rxns(idsFru)), ...
        setdiff(inactives, fructoseRelated))), 'Unexpected blocked set with fructose open');
end

% use first available LP solver for structural and option tests
changeCobraSolver(solverPkgs.LP{1}, 'LP', 0);

% --- 2. Seeded reproducibility, detectionCutoff, solverTol, and printLevel ---
idsA = spectraCC(model, 1e-4, 'stoichiometry', 42);
idsB = spectraCC(model, 1e-4, 'stoichiometry', 42);
assert(isequal(idsA, idsB), 'Seeded spectraCC runs must match identically');

idsDefaultCutoff = spectraCC(model, 1e-4, 'stoichiometry', 42, 0.99 * 1e-4);
assert(isequal(idsDefaultCutoff, idsA), 'Explicit default detectionCutoff changed output');

idsDefaultTol = spectraCC(model, 1e-4, 'stoichiometry', 42, [], true, 'default');
assert(numel(idsDefaultTol) == 87, 'solverTol = ''default'' failed on ecoli_core_model');

idsScalarTol = spectraCC(model, 1e-4, 'stoichiometry', 42, [], true, 1e-8, 2);
assert(numel(idsScalarTol) == 87, 'Explicit scalar solverTol failed on ecoli_core_model');

% solverTol below 1e-9 floor emits spectraCC:belowFloor warning and clamps to 1e-9
lastwarn('');
idsClamped = spectraCC(model, 1e-4, 'stoichiometry', 42, [], true, 1e-12);
[~, warnId] = lastwarn();
assert(strcmp(warnId, 'spectraCC:belowFloor'), 'Expected spectraCC:belowFloor warning');
assert(numel(idsClamped) == 87, 'Clamped solverTol changed consistent count');

% fixed-point check on pruned consistent model (also exercises printLevel = 1 consistent banner)
blockedRxns = model.rxns(setdiff(1:numel(model.rxns), idsA));
consistentModel = removeRxns(model, blockedRxns, 'metFlag', false);
consistentNoCsense = rmfield(consistentModel, 'csense');
idsAgain = spectraCC(consistentNoCsense, 1e-4, 'stoichiometry', 1, [], true, [], 1);
assert(numel(idsAgain) == numel(consistentModel.rxns), ...
    'Pruned consistent model is not a fixed point (%d of %d kept)', ...
    numel(idsAgain), numel(consistentModel.rxns));

% --- 3. Empty model, reverse-only irreversible reactions, and reverse-pass V mode ---
emptyModel = struct('S', sparse(0, 0), 'lb', zeros(0, 1), 'ub', zeros(0, 1), ...
    'rxns', {{}}, 'mets', {{}});
[emptyIds, emptyOrient, emptyV] = spectraCC(emptyModel);
assert(isempty(emptyIds) && isempty(emptyOrient) && isempty(emptyV), ...
    'Empty model should return empty outputs');

% Network with a reverse-only reaction (lb < 0, ub <= 0), two anti-forward reversible
% reactions discovered exclusively by LPreverseCC (w1 - w2 - w3 <= 1.1 - 2.0 < 0 in
% LPforwardCC), an independent forward pair discovered by LPforwardCC, and a fixed-zero reaction
revNet = createModel();
revNet = addReaction(revNet, 'R_in_revOnly', 'reactionFormula', 'A[c] -> ', ...
    'lowerBound', -10, 'upperBound', 0, 'printLevel', 0);
revNet = addReaction(revNet, 'R_mid_negRev', 'reactionFormula', 'B[c] <=> A[c]', ...
    'lowerBound', -10, 'upperBound', 10, 'printLevel', 0);
revNet = addReaction(revNet, 'R_out_negRev', 'reactionFormula', ' <=> B[c]', ...
    'lowerBound', -10, 'upperBound', 10, 'printLevel', 0);
revNet = addReaction(revNet, 'R_fwd_in', 'reactionFormula', ' -> D[c]', ...
    'lowerBound', 0, 'upperBound', 10, 'printLevel', 0);
revNet = addReaction(revNet, 'R_fwd_out', 'reactionFormula', 'D[c] -> ', ...
    'lowerBound', 0, 'upperBound', 10, 'printLevel', 0);
revNet = addReaction(revNet, 'R_zero', 'reactionFormula', 'A[c] -> B[c]', ...
    'lowerBound', 0, 'upperBound', 0, 'printLevel', 0);
[revIds, revOrient, revV] = spectraCC(revNet, 1e-4, 'stoichiometry', 1);
assert(isequal(revIds, [1; 2; 3; 4; 5]), 'Expected reactions 1..5 consistent and R_zero blocked');
assert(isequal(revOrient, [-1; 1; 1; 1; 1; 1]), 'Expected orientation -1 only on reverse-only reaction');
assert(size(revV, 2) == 2, 'Expected both forward and reverse passes to contribute modes to V');
assert(norm(revNet.S * revV, inf) <= feasCheckTol, 'Unflipped V violates S*V = 0');

% --- 4. Stoichiometry (S*v = 0) vs Topology (S*v >= 0) ---
% Meneco Fig. 2a network: mass balance forces v2*(n - 2) == 0 at steady state,
% whereas topological accumulation (S*v >= 0) accepts all n in {1, 2, 3}.
toyIDs = {'r1', 'r2', 'r3', 'r4', 'r5', 'r6'};
for coeff = 1:3
    formulas = {' -> S[c]', sprintf('S[c] -> b[c] + %d a[c]', coeff), ...
                'b[c] + a[c] -> d[c]', 'a[c] -> c[c]', ...
                'd[c] + c[c] -> T1[c]', 'T1[c] -> '};
    toy = createModel();
    for i = 1:numel(toyIDs)
        toy = addReaction(toy, toyIDs{i}, 'reactionFormula', formulas{i}, ...
            'lowerBound', 0, 'upperBound', 1000, 'printLevel', 0);
    end
    toy.dxdt = ones(numel(toy.mets), 1);

    nSteady = numel(spectraCC(toy, 1e-4, 'stoichiometry', 0, [], false));
    nAccumCoupled = numel(spectraCC(toy, 1e-4, 'topology', 0, [], true));
    nAccumPlain = numel(spectraCC(toy, 1e-4, 'topology', 0, [], false));

    expectedSteady = 0;
    if coeff == 2
        expectedSteady = 6;
    end
    assert(nSteady == expectedSteady, ...
        'At coeff=%d steady state should accept %d reactions, got %d', coeff, expectedSteady, nSteady);
    assert(nAccumCoupled == 6 && nAccumPlain == 6, ...
        'At coeff=%d topological accumulation should accept all 6 reactions', coeff);
end

% Missing consumer vs missing producer
ids8 = {'r1', 'r2', 'r3', 'r4', 'r5', 'r6', 'r7', 'r8'};
variants = { ...
    {' -> A[c]', 'A[c] -> B[c]', 'B[c] -> C[c]', 'B[c] -> D[c]', ...
     'D[c] -> ', 'A[c] -> E[c]', 'E[c] -> F[c]', 'F[c] -> D[c]'}, ...
    {' -> A[c]', 'A[c] -> B[c]', 'C[c] -> B[c]', 'B[c] -> D[c]', ...
     'D[c] -> ', 'A[c] -> E[c]', 'E[c] -> F[c]', 'F[c] -> D[c]'}};
expectedAccum = [8, 7];
for vIdx = 1:2
    net = createModel();
    for i = 1:numel(ids8)
        net = addReaction(net, ids8{i}, 'reactionFormula', variants{vIdx}{i}, ...
            'lowerBound', 0, 'upperBound', 1000, 'printLevel', 0);
    end
    net = rmfield(net, {'b', 'csense'});
    assert(numel(spectraCC(net, 1e-4, 'stoichiometry', 0, [], false)) == 7, ...
        'Variant %d steady state should keep 7 reactions', vIdx);
    assert(numel(spectraCC(net, 1e-4, 'topology', 0, [], false)) == expectedAccum(vIdx), ...
        'Variant %d topology should keep %d reactions', vIdx, expectedAccum(vIdx));
end

% --- 5. Coupled anti-parallel reversible rays never stall (Proposition 1) ---
coupledRay = createModel();
coupledRay = addReaction(coupledRay, 'R1_irr', 'reactionFormula', ' -> 100 A[c] + 100 B[c]', ...
    'lowerBound', 0, 'upperBound', 1000, 'printLevel', 0);
coupledRay = addReaction(coupledRay, 'R2_rev', 'reactionFormula', 'A[c] <=> C[c]', ...
    'lowerBound', -1000, 'upperBound', 1000, 'printLevel', 0);
coupledRay = addReaction(coupledRay, 'R3_rev', 'reactionFormula', ' <=> C[c] + B[c]', ...
    'lowerBound', -1000, 'upperBound', 1000, 'printLevel', 0);
for s = 1:30
    found = spectraCC(coupledRay, 1e-4, 'stoichiometry', s);
    assert(numel(found) == 3, ...
        'Coupled anti-parallel ray falsely reported blocked on seed %d', s);
end

% --- 6. Coupling constraints (useCoupling default true, matching fastcc, vs false) and extra vars E ---
bio = model.rxns{model.c ~= 0};
gated = changeRxnBounds(model, bio, 0, 'u');
gated = addCOBRAConstraints(gated, {'PGI', bio}, 0.01, ...
    'c', [1, -1000], 'dsense', 'L', 'ConstraintID', 'gatePGIup');
gated = addCOBRAConstraints(gated, {'PGI', bio}, 0.01, ...
    'c', [-1, -1000], 'dsense', 'L', 'ConstraintID', 'gatePGIdown');

coupledDefault = spectraCC(gated, 0.1, 'stoichiometry', 1);
plainNoCoupling = spectraCC(gated, 0.1, 'stoichiometry', 1, [], false);
assert(numel(coupledDefault) == 83 && numel(plainNoCoupling) == 84, ...
    'Expected coupling to exclude PGI by default (83 vs 84), got %d vs %d', ...
    numel(coupledDefault), numel(plainNoCoupling));
assert(isequal(setdiff(gated.rxns(plainNoCoupling), gated.rxns(coupledDefault)), {'PGI'}), ...
    'Expected PGI to be the reaction excluded by coupling constraints');

% Extra variable E support
modelWithE = createModel();
modelWithE = addReaction(modelWithE, 'R1', 'reactionFormula', 'A[c] -> ', ...
    'lowerBound', 0, 'upperBound', 10, 'printLevel', 0);
modelWithE.E = sparse(1, 1, 1, 1, 1);
modelWithE.evarlb = 0;
modelWithE.evarub = 10;
modelWithE.evarc = 0;
modelWithE.evars = {'evar1'};
assert(numel(spectraCC(modelWithE, 1e-4)) == 1, ...
    'Extra variable E supplying A[c] should make R1 consistent when useCoupling = true');
assert(isempty(spectraCC(modelWithE, 1e-4, 'stoichiometry', 1, [], false)), ...
    'Ignoring extra variable E with useCoupling = false should leave R1 blocked');

% --- 7. Forced-negative reversible reaction & infeasible model handling ---
forcedNeg = struct();
forcedNeg.mets = {'A'; 'B'; 'C'};
forcedNeg.rxns = {'EX_A'; 'EX_B'; 'r1'; 'EX_C'; 'r2'};
forcedNeg.S = sparse([-1, 0, -1,  0,  1;
                       0, 1,  1,  0,  0;
                       0, 0,  0, -1, -1]);
forcedNeg.lb = [0; 1e-3; -5e-3; -10; 0];
forcedNeg.ub = [10; 10; 10; 10; 10];
forcedNeg.b = zeros(3, 1);
forcedNeg.c = zeros(5, 1);
forcedNeg.csense = repmat('E', 3, 1);
forcedNeg.osenseStr = 'max';

lastwarn('');
idsForcedNeg = spectraCC(forcedNeg, 1e-2);
[warnMsg, ~] = lastwarn();
assert(~contains(warnMsg, 'LP solution may not be optimal'), ...
    'spectraCC hit a non-optimal LP on forced-negative reversible model: %s', warnMsg);
assert(isempty(setxor(forcedNeg.rxns(idsForcedNeg), {'EX_A'; 'EX_C'; 'r2'})), ...
    'Unexpected consistent set on forced-negative reversible model');

% Infeasible model returns empty consistent set and emits spectraCC:nonOptimalLP warning
infeasModel = createModel();
infeasModel = addReaction(infeasModel, 'R_infeas', 'reactionFormula', 'A[c] -> B[c]', ...
    'lowerBound', 1, 'upperBound', 10, 'printLevel', 0);
lastwarn('');
idsInfeas = spectraCC(infeasModel, 1e-4, 'stoichiometry', 1, [], true, [], 1);
[~, infeasWarnId] = lastwarn();
assert(isempty(idsInfeas), 'Infeasible model must return no consistent reactions');
assert(strcmp(infeasWarnId, 'spectraCC:nonOptimalLP'), 'Expected spectraCC:nonOptimalLP warning');

% --- 8. findFluxConsistentSubset integration (spectraCC and null_spectraCC, default unchanged) ---
[~, rxnBoolDefault] = findFluxConsistentSubset(model);
[~, rxnBoolSpectra] = findFluxConsistentSubset(model, struct('method', 'spectraCC', 'epsilon', 1e-4));
[~, rxnBoolSpectraFull] = findFluxConsistentSubset(model, struct('method', 'spectraCC', ...
    'epsilon', 1e-4, 'consistencyType', 'stoichiometry', 'seed', 0, ...
    'detectionCutoff', 0.99 * 1e-4, 'useCoupling', true, 'solverTol', 1e-9, 'modeFlag', 1));
[~, rxnBoolNullSpectra] = findFluxConsistentSubset(model, struct('method', 'null_spectraCC', 'epsilon', 1e-4));
[~, rxnBoolGated] = findFluxConsistentSubset(gated, struct('method', 'spectraCC', 'epsilon', 0.1));

assert(nnz(rxnBoolDefault) == 87 && isequal(rxnBoolDefault, rxnBoolSpectra), ...
    'findFluxConsistentSubset with spectraCC disagrees with default fastcc on ecoli_core_model');
assert(isequal(rxnBoolSpectra, rxnBoolSpectraFull) && isequal(rxnBoolSpectra, rxnBoolNullSpectra), ...
    'spectraCC full-param and null_spectraCC modes disagree on ecoli_core_model');
assert(nnz(rxnBoolGated) == 83, 'findFluxConsistentSubset with spectraCC did not enforce model.C');

% --- 9. Input validation error paths ---
assert(verifyCobraFunctionError('spectraCC', 'inputs', {model, -1}));
assert(verifyCobraFunctionError('spectraCC', 'inputs', {model, 1e-4, 'stoichometry'}));
assert(verifyCobraFunctionError('spectraCC', 'inputs', {model, 1e-4, 'stoichiometry', [], 0}));
assert(verifyCobraFunctionError('spectraCC', 'inputs', {model, 1e-4, 'stoichiometry', [], [], true, -1}));
assert(verifyCobraFunctionError('spectraCC', 'inputs', {model, 1e-4, 'stoichiometry', [], [], true, 'invalid'}));

badCModel = model;
badCModel.C = sparse(1, 3);
assert(verifyCobraFunctionError('spectraCC', 'inputs', {badCModel, 1e-4}));

badDModel = model;
badDModel.C = sparse(1, numel(model.rxns));
assert(verifyCobraFunctionError('spectraCC', 'inputs', {badDModel, 1e-4}));

badDsenseModel = badDModel;
badDsenseModel.d = 0;
assert(verifyCobraFunctionError('spectraCC', 'inputs', {badDsenseModel, 1e-4}));

fprintf('Done.\n');

% return to original directory
cd(currentDir)
