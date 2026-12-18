function initWorktree()
% Initialises the toolbox of this worktree without saving the MATLAB path (agent mode), then
% probes the solvers as the default initialisation does, and selects gurobi for all problem
% types, as CI does (feature 20261218-204616-certify-witness-ci-fixes).
global SOLVERS
root = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
cd(root);
initCobraToolbox(false, 'agent');
names = setdiff(fieldnames(SOLVERS), {'cplex_direct', 'ibm_cplex', 'cplexlp', 'tomlab_cplex', 'mosek'});
for i = 1:numel(names)
    [ok, installed] = changeCobraSolver(names{i}, SOLVERS.(names{i}).type{1}, 0, 1);
    SOLVERS.(names{i}).working = logical(ok);
    SOLVERS.(names{i}).installed = logical(installed);
end
changeCobraSolver('gurobi', 'all', 0);
working = names(cellfun(@(n) SOLVERS.(n).working, names));
fprintf('initWorktree: %s; working solvers: %s\n', root, strjoin(working', ' '));
end
