% The COBRAToolbox: testCertifyFluxSigns.m
%
% Purpose:
%     - Test the per-reaction certificate of nonzero flux: zero, certified
%       forward, certified reverse or undecided, with the per-reaction margin
%       and an exactly feasible witness
%
% Function under test:
%     src/analysis/FBA/certifyFluxSigns.m
%
% Tier (Constitution III-Coverage):
%     Tier 3 - optimisation; ecoli_core_model witnesses from gurobi (vertex,
%     and barrier without crossover) and hand-built cases. Classes are
%     asserted exactly; the witness residuals with certTol. No stored
%     solution vectors.
%
% Coverage exemptions:
%     Line 269: unreachable for finite data, the matrix solved there is
%     AF*AF' + mu*I with mu > 0, positive definite, so its solution is finite.
%
% Known defects documented (NOT tested, NOT fixed here):
%     None found.
%
% Authors:
%     - Ronan Fleming, 2026 (certified-zero feature)

currentDir = pwd;
fileDir = fileparts(which('testCertifyFluxSigns'));
cd(fileDir);

solvers = prepareTest('needsLP', true, 'useSolversIfAvailable', {'gurobi'});

certTol = 1e-9;
feasTol = getCobraSolverParams('LP', 'feasTol');
param = struct('certTol', certTol, 'feasTol', feasTol);

%% (c) hand-built: forced by bounds, undecided, coupling row, rank-deficient support
% R1: A -> B, EX_B: B ->, EX_A: -> A; v = [1 1 1] is exactly feasible
toy.S = sparse([-1 0 1; 1 -1 0]);   % rows A, B; columns R1, EX_B, EX_A
toy.lb = [0; 0; 0];
toy.ub = [10; 10; 10];
[sc, mg, rep] = certifyFluxSigns(toy, [1; 1; 1], param);
assert(isequal(sc, int8([1; 1; 1])) && all(mg == 0) && rep.witnessFeasible);
% a reverse flux, forced by its bounds
toyRev = toy;
toyRev.lb = [-10; -10; -10];
toyRev.ub = [-0.5; 10; 10];
[sc, ~, rep] = certifyFluxSigns(toyRev, [-1; -1; -1], param);
assert(isequal(sc, int8([-1; -1; -1])) && rep.nForcedByBounds == 1);
% a residual of 1e-7 that only a fixed (zero) entry could remove: undecided
toyU = toy;
toyU.S = sparse([-1 0 1 0; 1 -1 0 1]);   % extra column EX_B2 (uptake of B), zero in v
toyU.lb = [0; 0; 0; 0];
toyU.ub = [10; 10; 10; 10];
v = [1; 1; 1 + 1e-7; 0];                % row A is off by 1e-7
[sc, mg, rep] = certifyFluxSigns(toyU, v, param);
assert(rep.witnessFeasible);             % R1, EX_A have room and absorb the residual
assert(all(sc(1:3) == 1) && sc(4) == 0 && all(mg(1:3) < abs(v(1:3))));
% the same residual with every nonzero entry at its upper bound: nothing can move
toyB = toyU;
toyB.ub = v;
toyB.ub(4) = 10;
[sc, ~, rep] = certifyFluxSigns(toyB, v, param);
% the entries of the rows that cannot be satisfied are set to zero in the witness, which ends
% as the zero flux: feasible, and it certifies nothing
assert(all(sc(1:3) == 2) && sc(4) == 0 && rep.nUndecided == 3);
assert(rep.witnessFeasible && all(rep.correctedFlux == 0));
% a row that cannot be satisfied leaves only its own entries undecided: R3 consumes C at 1e-6
% and nothing produces C (R4 is zero), while R1, EX_B, EX_A are exactly balanced
toyP.S = sparse([-1 0 1 0 0; 1 -1 0 0 0; 0 0 0 -1 1]);   % rows A, B, C; columns R1, EX_B, EX_A, R3, R4
toyP.lb = zeros(5, 1);
toyP.ub = 10 * ones(5, 1);
vP = [1; 1; 1; 1e-6; 0];
[sc, mg, rep] = certifyFluxSigns(toyP, vP, param);
assert(isequal(sc, int8([1; 1; 1; 2; 0])) && rep.nUndecided == 1 && isinf(mg(4)));
% the witness is feasible and keeps the certified signs
w = rep.correctedFlux;
assert(rep.witnessFeasible && norm(toyP.S * w, inf) <= certTol);
% R3 is driven to the scale of certTol (not certified), the certified entries stay positive
assert(all(w >= toyP.lb - certTol & w <= toyP.ub + certTol) && all(w(1:3) > 0) && abs(w(4)) <= certTol);
% an active coupling row: R1 + EX_B <= 2 is active and kept satisfied by the witness
toyC = toyU;
toyC.C = sparse([1 1 0 0]);
toyC.d = 2;
toyC.dsense = 'L';
[sc, ~, rep] = certifyFluxSigns(toyC, v, param);
assert(rep.witnessFeasible && all(sc(1:3) == 1));
assert(toyC.C * rep.correctedFlux <= 2 + certTol);
% a rank-deficient support: two identical columns
toyR.S = sparse([-1 -1 0 1; 1 1 -1 0]);   % R1a, R1b: A -> B; EX_B; EX_A
toyR.lb = zeros(4, 1);
toyR.ub = 10 * ones(4, 1);
vR = [0.5; 0.5; 1; 1 + 1e-7];
[sc, ~, rep] = certifyFluxSigns(toyR, vR, param);
assert(rep.witnessFeasible && all(sc == 1));
assert(norm(toyR.S * rep.correctedFlux, inf) <= certTol);
% a correction that moves an entry past its bound by less than certTol: the entry is held, not
% clipped. Clipping R1 to its bound would leave 2 x 5.3e-10 > certTol in row A, every entry would
% then be set to zero, and the exactly feasible flux would be left undecided.
toyO.S = sparse([-2 0 1; 2 -1 0]);   % R1: 2 A -> 2 B; EX_B; EX_A
toyO.lb = zeros(3, 1);
toyO.ub = 10 * ones(3, 1);
vO = [1; 2; 2 + 3e-9];                 % row A is off by 3e-9
dO = -toyO.S' * ((toyO.S * toyO.S') \ (toyO.S * vO));   % least-norm correction: R1 moves by 6.7e-10
toyO.ub(1) = vO(1) + 0.2 * dO(1);      % the correction overshoots this bound by 5.3e-10 < certTol
[sc, ~, rep] = certifyFluxSigns(toyO, vO, param);
assert(rep.witnessFeasible && isequal(sc, int8([1; 1; 1])), 'An overshoot below certTol must not undo the certificate.');
assert(norm(toyO.S * rep.correctedFlux, inf) <= certTol && rep.correctedFlux(1) <= toyO.ub(1));
% a row the free entries cannot reach: R3 is at its upper bound, so it is held and the residual
% of row C is left to the minimum-norm least-squares fallback, then to the zero entries
toyPU = toyP;
toyPU.ub(4) = 1e-6;
[sc, ~, rep] = certifyFluxSigns(toyPU, vP, param);
assert(strcmp(rep.method, 'lsqminnorm') && rep.witnessFeasible && isequal(sc, int8([1; 1; 1; 2; 0])));
% senses given, and a coupling row without d or dsense (defaults 0 and 'L'): R1 - EX_B <= 0 is active
toyD = toyU;
toyD.csense = ['E'; 'E'];
toyD.C = sparse([1 -1 0 0]);
[sc, ~, rep] = certifyFluxSigns(toyD, v, param);
assert(rep.witnessFeasible && all(sc(1:3) == 1) && toyD.C * rep.correctedFlux <= certTol);
% every entry forced by its bounds and at its upper bound: nothing can move and nothing may be
% zero, so the witness stays infeasible, and the bounds alone certify the signs
toyF = toy;
vF = [1; 1; 1 + 1e-7];
toyF.lb = [0.5; 0.5; 0.5];
toyF.ub = vF;
[sc, mg, rep] = certifyFluxSigns(toyF, vF, param);
assert(~rep.witnessFeasible && isequal(sc, int8([1; 1; 1])) && all(mg == 0));
assert(rep.nForcedByBounds == 3 && rep.nUndecided == 0);
% a model without rows: any flux within its bounds is feasible, so each nonzero entry is certified
toyE.S = sparse(0, 2);
toyE.lb = [-10; -10];
toyE.ub = [10; 10];
[sc, ~, rep] = certifyFluxSigns(toyE, [1; -1], param);
assert(rep.witnessFeasible && isequal(sc, int8([1; -1])), 'A model without rows must certify its nonzero entries.');
% the summary is printed with printLevel > 0
consoleText = evalc('certifyFluxSigns(toy, [1; 1; 1], struct(''printLevel'', 1));');
assert(contains(consoleText, 'certifyFluxSigns: 0 zero, 3 forward, 0 reverse, 0 undecided'));

%% (d) errors
assert(verifyCobraFunctionError('certifyFluxSigns', 'inputs', {toy, [1; 1]}, ...
    'testMessage', 'certifyFluxSigns: v, model.lb and model.ub must have 3 entries (columns of model.S).'));
assert(verifyCobraFunctionError('certifyFluxSigns', 'inputs', {toy, [1; Inf; 1]}, ...
    'testMessage', 'certifyFluxSigns: v must be finite.'));
toyWrongSense = toy;
toyWrongSense.csense = 'E';   % one sense for two rows
assert(verifyCobraFunctionError('certifyFluxSigns', 'inputs', {toyWrongSense, [1; 1; 1]}, ...
    'testMessage', 'certifyFluxSigns: b/d and csense/dsense must match the rows of S and C.'));

%% (a) vertex witnesses and (b) barrier witnesses on e_coli_core, with gurobi
if any(strcmp(solvers.LP, 'gurobi'))
    changeCobraSolver('gurobi', 'LP', 0);
    S = load('ecoli_core_model.mat');
    model = S.model;
    n = numel(model.rxns);
    LP = buildOptProblemFromModel(model);
    for seed = 1:3
        rng(seed);
        LP.c = zeros(n, 1);
        LP.c(randperm(n, 5)) = randn(5, 1);
        LP.osense = -1;
        % (a) vertex (default gurobi settings)
        sol = solveCobraLP(LP);
        assert(sol.stat == 1);
        v = sol.full(1:n);
        [sc, mg, rep] = certifyFluxSigns(model, v, param);
        assert(rep.nUndecided == 0);
        assert(all(sc(v > 0) == 1) && all(sc(v < 0) == -1) && all(sc(v == 0) == 0));
        assert(max(mg(sc == 1 | sc == -1)) <= 1e-10);
        % (b) barrier without crossover, noise left in place
        sol = solveCobraLP(LP, 'Method', 2, 'Crossover', 0, 'zeroNoise', 0);
        assert(sol.stat == 1);
        v = sol.full(1:n);
        [sc, ~, rep] = certifyFluxSigns(model, v, param);
        w = rep.correctedFlux;
        certified = sc == 1 | sc == -1;
        assert(rep.witnessFeasible);
        assert(norm(model.S * w, inf) <= certTol);
        assert(all(w >= model.lb - certTol & w <= model.ub + certTol));
        assert(all(sign(w(certified)) == sign(v(certified))));
        assert(all(abs(v(sc == 2)) <= feasTol));
    end
end

cd(currentDir)
