% T002/T031 evidence: thermodynamic flux consistency on e_coli_core and the loop model.
% Set variable tag ('before' or 'after') before running.
fd = fileparts(mfilename('fullpath'));
if ~exist('tag','var'), tag = 'before'; end
S = load('ecoli_core_model.mat');
ecoli = S.model;
rng(0);
m = checkModelProperties(ecoli, 0);
ev.ecoli.rxns = m.rxns;
ev.ecoli.thermo = m.thermoFluxConsistentRxnBool;
ev.ecoli.fwd = m.thermoFwdFluxConsistentRxnBool;
ev.ecoli.rev = m.thermoRevFluxConsistentRxnBool;
sol = optimizeCbModel(ecoli);
ev.ecoli.fbaFull = sol.x;
global CBT_LP_SOLVER
lpSolver = CBT_LP_SOLVER;
if changeCobraSolver('mosek', 'LP', 0)
    solM = optimizeCbModel(ecoli);
    ev.ecoli.fbaFullMosek = solM.x;
    changeCobraSolver(lpSolver, 'LP', 0);
end
loop = buildLoopModel();
for seed = 1:5
    rng(seed);
    ml = checkModelProperties(loop, 0);
    ev.loop.thermo(:, seed) = ml.thermoFluxConsistentRxnBool;
end
ev.loop.rxns = loop.rxns;
labels = cell(7, 1);
if changeCobraSolver('gurobi', 'LP', 0)
    LP = buildOptProblemFromModel(ecoli);
    methods = -1:5;
    for k = 1:numel(methods)
        s = solveCobraLP(LP, 'Method', methods(k));
        labels{k} = sprintf('Method %d -> lpmethod ''%s''', methods(k), s.lpmethod);
    end
    changeCobraSolver(lpSolver, 'LP', 0);
end
ev.gurobiLabels = labels;
save(fullfile(fd, ['thermo-' tag '.mat']), 'ev');
fid = fopen(fullfile(fd, ['ecoli-' tag '.txt']), 'w');
fprintf(fid, '%s; LP solver %s\n', version, lpSolver);
fprintf(fid, 'e_coli_core: %d rxns, thermo consistent %d, fwd %d, rev %d\n', numel(m.rxns), nnz(ev.ecoli.thermo), nnz(ev.ecoli.fwd), nnz(ev.ecoli.rev));
fprintf(fid, 'e_coli_core FBA objective (gurobi) %.10g\n', sol.f);
for seed = 1:5
    fprintf(fid, 'loop model seed %d: thermo consistent = %s\n', seed, strjoin(loop.rxns(ev.loop.thermo(:, seed))', ', '));
end
fprintf(fid, '%s\n', labels{:});
fclose(fid);
type(fullfile(fd, ['ecoli-' tag '.txt']))
