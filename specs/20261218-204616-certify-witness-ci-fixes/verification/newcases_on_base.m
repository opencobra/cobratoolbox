addpath('<worktree>/specs/20261218-204616-certify-witness-ci-fixes/verification'); initWorktree(); addpath('<folder holding certifyFluxSigns.m of cf1f85328>'); fprintf('SHADOW %s\n', which('certifyFluxSigns'));
param = struct('certTol', 1e-9, 'feasTol', 1e-6);
toyO.S = sparse([-2 0 1; 2 -1 0]); toyO.lb = zeros(3,1); toyO.ub = 10*ones(3,1); vO = [1; 2; 2 + 3e-9];
dO = -toyO.S'*((toyO.S*toyO.S')\(toyO.S*vO)); toyO.ub(1) = vO(1) + 0.2*dO(1);
[sc,~,rep] = certifyFluxSigns(toyO, vO, param); fprintf('BASE overshoot case: feasible %d sc %s\n', rep.witnessFeasible, mat2str(sc'));
toyE.S = sparse(0,2); toyE.lb = [-10;-10]; toyE.ub = [10;10];
[sc,~,rep] = certifyFluxSigns(toyE, [1;-1], param); fprintf('BASE no-row case: feasible %d sc %s\n', rep.witnessFeasible, mat2str(sc'));
runTestsByName({'testCertifyFluxSigns'});
