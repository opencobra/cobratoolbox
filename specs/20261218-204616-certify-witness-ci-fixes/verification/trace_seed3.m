function trace_seed3()
% The witness of the barrier-without-crossover flux of e_coli_core, seed 3: the case on which
% testCertifyFluxSigns fails on the base (feature 20261218-204616-certify-witness-ci-fixes).
initWorktree();
param = struct('certTol', 1e-9, 'feasTol', getCobraSolverParams('LP', 'feasTol'));
S = load('ecoli_core_model.mat');
model = S.model;
n = numel(model.rxns);
LP = buildOptProblemFromModel(model);
rng(3);
LP.c = zeros(n, 1);
LP.c(randperm(n, 5)) = randn(5, 1);
LP.osense = -1;
sol = solveCobraLP(LP, 'Method', 2, 'Crossover', 0, 'zeroNoise', 0);
v = sol.full(1:n);
[sc, ~, rep] = certifyFluxSigns(model, v, param);
w = rep.correctedFlux;
certified = sc == 1 | sc == -1;
undecidedMax = max([0; abs(v(sc == 2))]);
fprintf('TRACE stat %d; ||S v||inf %.3g\n', sol.stat, norm(model.S * v, inf));
fprintf('TRACE witnessFeasible %d, residual %.3g -> %.3g, method %s\n', rep.witnessFeasible, rep.residualBefore, rep.residualAfter, rep.method);
fprintf('TRACE ||S w||inf %.3g, bound violation %.3g\n', norm(model.S * w, inf), max([0; model.lb - w; w - model.ub]));
fprintf('TRACE %d zero, %d forward, %d reverse, %d undecided; largest |v| undecided %.3g (feasTol %g)\n', ...
    rep.nZero, rep.nForward, rep.nReverse, rep.nUndecided, undecidedMax, param.feasTol);
fprintf('TRACE certified signs equal to those of v: %d\n', all(sign(w(certified)) == sign(v(certified))));
end
