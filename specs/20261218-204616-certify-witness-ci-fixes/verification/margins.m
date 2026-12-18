function margins(seeds)
% Worst value of every solver-dependent, tolerance-based assertion of section (b) of
% testCertifyFluxSigns and of the exact-zero sections of testCycleFreeFlux, over seeds and
% gurobi thread settings (feature 20261218-204616-certify-witness-ci-fixes). The thread count
% is set by a gurobi.env file in the current folder, which gurobi reads whenever it creates an
% environment, so it also reaches the QP that cycleFreeFlux solves. One MARGIN line per
% assertion: worst value, tolerance, worst/tolerance.
if ~exist('seeds', 'var')
    seeds = 1:20;
end
initWorktree();
certTol = 1e-9;
feasTol = getCobraSolverParams('LP', 'feasTol');
param = struct('certTol', certTol, 'feasTol', feasTol);
S = load('ecoli_core_model.mat');
model = S.model;
n = numel(model.rxns);
LP = buildOptProblemFromModel(model);
envDir = tempname;
mkdir(envDir);
startDir = cd(envDir);
cleanup = onCleanup(@() cd(startDir));
loopModel = buildLoopModel();
loopInternal = logical([0; 0; 1; 1; 1; 1]);
residual = @(m, v) norm(m.S * v - m.b, inf);
boundViolation = @(m, v) max([0; m.lb - v; v - m.ub]);
W = struct();
for threads = [1, 2, 4, 0]
    fid = fopen(fullfile(envDir, 'gurobi.env'), 'w');
    if threads > 0
        fprintf(fid, 'Threads %d\n', threads);
    end
    fclose(fid);
    for seed = seeds
        rng(seed);
        LP.c = zeros(n, 1);
        LP.c(randperm(n, 5)) = randn(5, 1);
        LP.osense = -1;
        % (a) vertex
        sol = solveCobraLP(LP);
        W = worst(W, 'a.stat~=1 (count)', double(sol.stat ~= 1), 0);
        v = sol.full(1:n);
        [sc, mg, rep] = certifyFluxSigns(model, v, param);
        W = worst(W, 'a.nUndecided', rep.nUndecided, 0);
        W = worst(W, 'a.sign mismatches', nnz(sc(v > 0) ~= 1) + nnz(sc(v < 0) ~= -1) + nnz(sc(v == 0) ~= 0), 0);
        W = worst(W, 'a.max margin certified', max([0; mg(sc == 1 | sc == -1)]), 1e-10);
        % (b) barrier without crossover
        sol = solveCobraLP(LP, 'Method', 2, 'Crossover', 0, 'zeroNoise', 0);
        W = worst(W, 'b.stat~=1 (count)', double(sol.stat ~= 1), 0);
        v = sol.full(1:n);
        [sc, ~, rep] = certifyFluxSigns(model, v, param);
        w = rep.correctedFlux;
        certified = sc == 1 | sc == -1;
        if ~rep.witnessFeasible
            fprintf('INFEASIBLE witness: threads %d seed %d (%d undecided)\n', threads, seed, rep.nUndecided);
        end
        W = worst(W, 'b.witness infeasible (count)', double(~rep.witnessFeasible), 0);
        W = worst(W, 'b.||S w||inf', norm(model.S * w, inf), certTol);
        W = worst(W, 'b.bound violation of w', boundViolation(model, w), certTol);
        W = worst(W, 'b.sign mismatches', nnz(sign(w(certified)) ~= sign(v(certified))), 0);
        W = worst(W, 'b.max |v| undecided', max([0; abs(v(sc == 2))]), feasTol);
        W = worst(W, 'b.nUndecided', rep.nUndecided, NaN);
    end
    % testCycleFreeFlux, exact-zero sections, with gurobi
    for loopFlux = [0, 1e-8, 1e-6, 1e-4, 1e-3, 5e-3, 1e-2, 1, 100]
        [vLoop, ~, info] = cycleFreeFlux([-1; 1; 1; loopFlux; loopFlux; loopFlux], zeros(6, 1), loopModel, loopInternal);
        W = worst(W, 'cff(a) loop flux not exactly zero (count)', double(any(vLoop(4:6) ~= 0)), 0);
        W = worst(W, 'cff(a) ||S v - b||inf', residual(loopModel, vLoop), feasTol);
        W = worst(W, 'cff(a) bound violation', boundViolation(loopModel, vLoop), feasTol);
        W = worst(W, 'cff(a) recorded residualSteadyState', info.residualSteadyState, feasTol);
        W = worst(W, 'cff(a) recorded maxBoundViolation', info.maxBoundViolation, feasTol);
        W = worst(W, 'cff(a) not applied (count)', double(~info.applied), 0);
    end
    forced = loopModel;
    forced.lb(4) = 0.5;
    [vForced, ~, info] = cycleFreeFlux([-1; 1; 1; 1; 1; 1], zeros(6, 1), forced, loopInternal);
    W = worst(W, 'cff(b) ||S v - b||inf', residual(forced, vForced), feasTol);
    W = worst(W, 'cff(b) bound violation', boundViolation(forced, vForced), feasTol);
    W = worst(W, 'cff(b) not applied (count)', double(~info.applied), 0);
    vReg = cycleFreeFlux([-1; 1; 1; 1; 1; 1], zeros(6, 1), loopModel, loopInternal, struct('exactZero', false));
    W = worst(W, 'cff(c) regularised ||S v - b||inf', residual(loopModel, vReg), 10 * feasTol);
    W = worst(W, 'cff(c) regularised bound violation', boundViolation(loopModel, vReg), 10 * feasTol);
    [vTwo, ~, twoInfo] = cycleFreeFlux([[-1; 1; 1; 1; 1; 1], [-2; 2; 2; 1e-3; 1e-3; 1e-3]], zeros(6, 2), loopModel, loopInternal);
    for col = 1:2
        W = worst(W, 'cff(e) ||S v - b||inf', residual(loopModel, vTwo(:, col)), feasTol);
        W = worst(W, 'cff(e) bound violation', boundViolation(loopModel, vTwo(:, col)), feasTol);
        W = worst(W, 'cff(e) not applied (count)', double(~twoInfo(col).applied), 0);
    end
    [vRelaxed, ~, relaxedInfo] = cycleFreeFlux([-1; 1; 1; 1; 1; 1], zeros(6, 1), loopModel, loopInternal, struct('relaxBounds', true));
    W = worst(W, 'cff(f) ||S v - b||inf', residual(loopModel, vRelaxed), feasTol);
    W = worst(W, 'cff(f) bound violation', boundViolation(loopModel, vRelaxed), feasTol);
    W = worst(W, 'cff(f) not applied (count)', double(~relaxedInfo.applied), 0);
end
% pdco, section (i): once (no thread setting)
changeCobraSolver('pdco', 'LP', 0);
changeCobraSolver('pdco', 'QP', 0);
[vPdco, ~, pdcoInfo] = cycleFreeFlux([-1; 1; 1; 1; 1; 1], zeros(6, 1), loopModel, loopInternal);
fprintf('pdco (i): applied %d, basic %d\n', pdcoInfo.applied, pdcoInfo.basic);
W = worst(W, 'cff(i) pdco ||S v - b||inf', residual(loopModel, vPdco), feasTol);
W = worst(W, 'cff(i) pdco bound violation', boundViolation(loopModel, vPdco), feasTol);
vRegPdco = cycleFreeFlux([-1; 1; 1; 1; 1; 1], zeros(6, 1), loopModel, loopInternal, struct('exactZero', false));
W = worst(W, 'cff(c) regularised pdco ||S v - b||inf', residual(loopModel, vRegPdco), 10 * feasTol);
changeCobraSolver('gurobi', 'all', 0);
names = fieldnames(W);
for i = 1:numel(names)
    e = W.(names{i});
    fprintf('MARGIN %-45s worst %-10.3g tol %-8.3g ratio %.3g\n', e.name, e.value, e.tol, e.value / e.tol);
end
end

function W = worst(W, name, value, tol)
key = matlab.lang.makeValidName(name);
if ~isfield(W, key) || value > W.(key).value
    W.(key) = struct('name', name, 'value', value, 'tol', tol);
end
end

function loopModel = buildLoopModel()
% the loop model of testCycleFreeFlux: path R1: A -> D, loop A -> B -> C -> A, exchanges of A and D
loopModel = createModel();
loopModel = addMultipleMetabolites(loopModel, {'A[c]', 'B[c]', 'C[c]', 'D[c]'});
loopModel = addReaction(loopModel, 'EX_A', 'reactionFormula', 'A[c] <=> ', 'printLevel', 0);
loopModel = addReaction(loopModel, 'EX_D', 'reactionFormula', 'D[c] <=> ', 'printLevel', 0);
loopModel = addReaction(loopModel, 'R1', 'reactionFormula', 'A[c] -> D[c]', 'printLevel', 0);
loopModel = addReaction(loopModel, 'LOOP1', 'reactionFormula', 'A[c] -> B[c]', 'printLevel', 0);
loopModel = addReaction(loopModel, 'LOOP2', 'reactionFormula', 'B[c] -> C[c]', 'printLevel', 0);
loopModel = addReaction(loopModel, 'LOOP3', 'reactionFormula', 'C[c] -> A[c]', 'printLevel', 0);
loopModel.lb(:) = -1000;
loopModel.ub(:) = 1000;
loopModel.lb(3:6) = 0;
end
