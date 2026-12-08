function [v, basis] = LP7(J, model, LPproblem, epsilon, basis, allowNegative)
% Implementation of LP-7 for input set J (see FASTCORE paper).
% Maximises the number of feasible fluxes in J whose value is at least epsilon
%
% USAGE:
%
%    [v, basis] = LP7(J, model, LPproblem, epsilon, basis, allowNegative)
%
% INPUTS:
%    J:            indicies of irreversible reactions
%    model:        COBRA model structure
%    LPproblem:    LP problem structure derived from the model with fields:
%
%                    * .A - constraint (stoichiometric) matrix
%                    * .b - right hand side vector for `A*v = b`
%                    * .lb - lower bounds on the variables
%                    * .ub - upper bounds on the variables
%                    * .csense - constraint sense character array ({L, E, G})
%    epsilon:      tolerance (smallest flux considered nonzero)
%
% OPTIONAL INPUT:
%    basis:        basis to warm-start the LP solve
%    allowNegative: {(false), true}. false: 0 <= z_j <= epsilon, which forces
%                  v_j >= 0 for every j in J, so LP7 is infeasible when the
%                  network forces some v_j in J negative. true: the lower bound
%                  of z_j is min(0, LPproblem.lb(j)); then z_j = min(v_j, epsilon)
%                  is feasible for every feasible v, so LP7 is infeasible only if
%                  the model is. Identical to false when LPproblem.lb(J) >= 0.
%
% OUTPUTS:
%    v:            optimal steady state flux vector
%    basis:        basis returned by the LP solver
%

% .. Authors:
%       - Nikos Vlassis, Maria Pires Pacheco, Thomas Sauter, 2013 LCSB / LSRU, University of Luxembourg
%       - Ronan Fleming 17/10/14 Commenting of inputs/outputs/code
%       - Ronan Fleming 02/12/14 solveCobraLP compatible
%       - Thomas Pfau Sep 2018 Handling additional Constraints/variables.
%       - 2020 Ronan Fleming, Cv<=d compatible
%       - 2026 Ronan Fleming, optional allowNegative (used by fastcc)

nj = numel(J);
%[m,n] = size(model.S);
[m2,n2] = size(LPproblem.A);

% objective
f = -[zeros(n2,1); ones(nj,1)];

% S*v = b and C *v<= d if present
Aeq = [LPproblem.A, sparse(m2,nj)];
beq = LPproblem.b;

% inequalities
Ij = sparse(nj,n2);
Ij(sub2ind(size(Ij),(1:nj)',J(:))) = -1;
Aineq = sparse([Ij, speye(nj)]);
bineq = zeros(nj,1);

% bounds on v and z
%lb = [LPproblem.lb; -inf*ones(nj,1)];% 24 Nov 2020, this seems wrong
if exist('allowNegative','var') && ~isempty(allowNegative) && allowNegative
    % a reaction in J whose flux the network forces negative gives z_j < 0
    % instead of an infeasible LP; z_j >= lb_j is implied by z_j <= v_j
    % (equivalent to the earlier -inf bound, kept finite where lb_j is)
    lb = [LPproblem.lb; min(0, LPproblem.lb(J(:)))];
else
    lb = [LPproblem.lb; zeros(nj,1)];
end
ub = [LPproblem.ub; ones(nj,1)*epsilon];

basis=[];

% Set up LP problem
LP7problem.A=[Aeq;Aineq];
LP7problem.b=[beq;bineq];
LP7problem.lb=lb;
LP7problem.ub=ub;
LP7problem.c=f;
LP7problem.osense=1;%minimise
LP7problem.csense = [LPproblem.csense; repmat('L',nj,1)];

if ~exist('basis','var') && 0 %cant reuse basis without size change
    solution = solveCobraLP(LP7problem);
else
    if ~isempty(basis)
        LP7problem.basis=basis;
        solution = solveCobraLP(LP7problem);
    else
        solution = solveCobraLP(LP7problem);
    end
end

if isfield(solution,'basis')
    basis=solution.basis;
else
    basis=[];
end

if solution.stat~=1
    fprintf('%s%s\n',num2str(solution.stat),' = solution.stat')
    fprintf('%s%s\n',num2str(solution.origStat),' = solution.origStat')
    warning('LP solution may not be optimal')
end

x=solution.full;

if ~isempty(x)
    v = x(1:n2);
else
    v=nan(n2,1);
end
end

