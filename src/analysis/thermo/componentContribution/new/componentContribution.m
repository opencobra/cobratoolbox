function [model, solution] = componentContribution(model, combinedModel, param)
% Perform the component contribution method
%
% Note, we assume DfG0 for '[H+]' is zero
%
% USAGE:
%
%    [model, solution] = componentContribution(model, combinedModel, param)
%
% INPUTS:
%    model:             COBRA model structure with fields:
%
%                         * .S - `m x n` stoichiometric matrix
%                         * .SIntRxnBool - `n x 1` boolean, true for internal reactions
%                         * .SConsistentRxnBool - `n x 1` boolean, true for stoichiometrically consistent reactions (used if present)
%                         * .transportRxnBool - `n x 1` boolean, true for transport reactions (computed internally if absent)
%    combinedModel:     structure of combined training and test data with fields:
%
%                         * .S - `k x n` stoichiometric matrix of the combined data
%                         * .DrG0 - `n x 1` experimental standard reaction Gibbs energy
%                         * .dG0 - legacy name for the standard reaction Gibbs energy, renamed to `.DrG0` if present
%                         * .G - `k x g` group incidence matrix
%                         * .groups - `g x 1` cell array of group definitions
%                         * .test2CombinedModelMap - `m x 1` mapping of model metabolites to combinedModel metabolites
%
% OPTIONAL INPUTS:
%    param:             structure with optional fields:
%
%                         * .thermoPrediction - explicit comparison request. Set estimator to
%                           'componentContribution' or 'bayesianRidge'. Supply evidenceID,
%                           representation, reference and optional conditions. observationError
%                           is a factor with one row per training observation in kJ/mol.
%                           Request both outputs. The input model is returned unchanged.
%                         * .debug - if true (default), populate `solution` with intermediate quantities
%
% OUTPUTS:
%    model:             COBRA model structure with added fields:
%
%                         * .DfG0 - `m x 1` component contribution standard Gibbs energies of formation
%                         * .DfG0_Uncertainty - `m x 1` uncertainty in `.DfG0`
%                         * .unconstrainedDfG0_cc - `m x 1` boolean, metabolite estimates partially unconstrained by the group fit
%                         * .DrG0 - `n x 1` standard reaction Gibbs energies
%                         * .DrG0_Uncertainty - `n x 1` uncertainty in `.DrG0`
%                         * .unconstrainedDrG0_cc - `n x 1` boolean, reaction estimates partially unconstrained by the group fit
%                         * .DfG0_cc_cov - `m x m` covariance matrix of metabolite standard Gibbs energies
%                         * .DrG0_cc_cov - `n x n` covariance matrix of reaction standard Gibbs energies
%                         * .DfG0_cov - `m x m` metabolite covariance matrix, referenced in an internal diagnostic message
%                         * .V_rc - `m x m` reactant-contribution covariance component (alternative code path)
%                         * .V_gc - `m x m` group-contribution covariance component (alternative code path)
%                         * .V_inf - `m x m` unconstrained covariance component (alternative code path)
%                         * .PR_S - projection matrix onto the range of S (alternative code path)
%                         * .PN_St - projection matrix onto the null space of S transpose (alternative code path)
%                         * .PN_StGGt - projection matrix onto the null space of (S transpose times G) transpose (alternative code path)
%    solution:          .prediction in comparison mode holds chemical and transformed
%                       kJ/mol, support flags and aligned uncertainty factors. Otherwise a structure of intermediate solution vectors and matrices
%                       when `param.debug` is true, otherwise empty

if exist('param', 'var') && isfield(param, 'thermoPrediction')
    if nargout < 2
        error('COBRA:componentContribution:Outputs', 'Request the second output for solution.prediction.');
    end
    solution.prediction = compareEstimate(model, combinedModel, param.thermoPrediction);
    return
end
if isfield(combinedModel, 'groupStatus') && ~all(combinedModel.groupDecomposableBool)
    error('COBRA:componentContribution:UnresolvedInput', ...
        'Review missing identities or request thermoPrediction for per-record exclusions.');
end
if ~isfield(model,'SIntRxnBool')
    model = findSExRxnInd(model);
end
if ~exist('param','var')
    param=struct();
end
if ~isfield(param,'debug')
    param.debug = 1;
end

fprintf('Running Component Contribution method\n');
if ~isfield(combinedModel,'DrG0')
    if isfield(combinedModel,'dG0')
        combinedModel.DrG0 = combinedModel.dG0;
        combinedModel = rmfield(combinedModel,'dG0');
    end
end
[S,G,DrG0]=deal(combinedModel.S, combinedModel.G, combinedModel.DrG0);
[mlt, nlt] = size(S);

%assert Generate an error when a condition is violated.
assert (size(G, 1) == mlt);
assert (size(DrG0, 1) == nlt);
assert (size(DrG0, 2) == 1);

%%
%[inv_A, r, P_R, P_N] = invertProjection(A, epsilon)
%     inv_A - the pseudoinverse of A
%     r     - the rank of A
%     P_R   - the projection matrix onto the range(A)
%     P_N   - the projection matrix onto the null(A')

method = 'lsqminnorm';

if 0
    % Linear regression for the reactant layer (aka RC)
    [inv_St, r_rc, PR_rc, PL_rc] = invertProjection(S');
    
    % calculate the reactant contribution
    dfG0_rc = inv_St*DrG0;
    drG0_rc = PR_rc*DrG0;
    
    % Linear regression for the group layer (aka GC)
    [inv_StG, r_gc, PR_gc, PL_gc] = invertProjection(S'*G);
    
    % calculate the group contribution
    DfG0_gc = inv_StG*DrG0;
    DrG0_gc = PR_gc*DrG0;
    
    % Calculate the component contribution
    DfG0_cc = dfG0_rc + G*DfG0_gc;
    
    %projection matrices onto range(S) and null(S')
    [~,~, PR_S, PL_S] = invertProjection(S);
    %DfG0_cc = P_R_S*inv_St*DrG0 + P_N_St*G*inv_StG*DrG0;
    %DfG0_cc = (P_R_S*inv_St + P_N_St*G*inv_StG) * DrG0;
    DfG0_cc = PR_S*dfG0_rc + PL_S*G*DfG0_gc;
    %DrG0_cc = S'*(P_R_S*inv_St + P_N_St*G*inv_StG) * DrG0;
    %DrG0_cc = S'*DfG0_cc;
    
    DrG0_cc = S'*DfG0_cc;
    
    % Calculate the residual of the reactant contribution
    e_rc = DrG0 - drG0_rc;
    %e_rc = (In - P_R_rc)*DrG0;
    
    %mean square error of reactant contribution (unweighted squared error divided by N - rank)
    MSE_rc = (e_rc' * e_rc) / (min(size(S)) - r_rc);
    
    % Calculate the residual of the group contribution
    e_gc = DrG0 - DrG0_gc;
    
    %mean square error of group contribution
    MSE_gc = (e_gc' * e_gc) / (min(size(S'*G)) - r_gc);
    

    %calculate the residual of the model
    e_m = e_gc - e_rc;
    
    %mean square error of component contribution model
    MSE_em = sqrt((e_m' * e_m) / (size(GS,2) - r_gc));
    
    MSE_inf = 1e10;
    
else
    
    % reactant contribution
    switch method
        case 'lsq'
            %Least-Squares Solution of Underdetermined System)
            DfG0_rc = S'\DrG0;
            % Warning: Rank deficient, rank = 520, tol =  1.450190e-09.
            % > In componentContribution (line 131)
        case 'lsqminnorm'
            DfG0_rc = lsqminnorm(S',DrG0);
    end
    
    % residual error (unweighted squared error divided by N - rank)
    e_rc = (DrG0 - S' * DfG0_rc);
    rankS = rank(full(S));
    MSE_rc = (e_rc' *  e_rc) / (size(S',2) - rankS);
    MAE_rc = mean(abs(e_rc));
    
    % group contribution
    StG = combinedModel.S'*combinedModel.G;
    switch method
        case 'lsq'
            %Least-Squares Solution of Underdetermined System
            DfG0_gc = StG\DrG0;
            %     Warning: Rank deficient, rank = 443, tol =  5.741722e-09.
            %     > In componentContribution (line 143)
        case 'lsqminnorm'
            DfG0_gc = lsqminnorm(StG,DrG0);
    end
    
    if isfield(combinedModel,'groups')
        boolH = strcmp('[H+]',combinedModel.groups);
        DfG0_gc(boolH)=0;
    end
    
    e_gc = (DrG0 - StG * DfG0_gc);
    %e_gc_m is the estimate of the group contribution modeling error 
    %it is given by the difference between the two residuals
    e_m = e_gc - e_rc;
    rankStG = rank(full(StG));
    MSE_gc = (e_gc' * e_gc) / (size(StG,2) - rankStG);
    MAE_gc = mean(abs(e_gc));
    MSE_m = (e_m' * e_m) / (size(StG,2) - rankStG);
    MAE_m = mean(abs(e_m));
    
    % component contribution
    %[inv_St, r_rc, PR_rc, PL_rc] = invertProjection(S');
    [~, ~, PR_S, PN_St] = subspaceProjector(S, 0, 'all');
    %zero out very small entries
    PR_S(abs(PR_S)<eps)=0;
    PN_St(abs(PN_St)<eps)=0;
    %DfG0_cc = (PR * inv_S' + PN_St * G * inv_GS')* DrG0;
    DfG0_cc = PR_S * DfG0_rc + PN_St * G * DfG0_gc;
    
    e_cc = (DrG0 - S' * DfG0_cc);
    MSE_cc = (e_cc' * e_cc) / (size(StG,2) - rankStG);
    MAE_cc = mean(abs(e_cc));
    
    %deal with missing vs zero estimates
    %identify the columns of St that are all zero, i.e., not constraining DfG0_rc(j)
    unconstrainedDfG0_rc = (sum(S'~=0,1)==0)';
    %set these corresponding group formation energies to 0
    DfG0_rc(unconstrainedDfG0_rc)=0;
    
    %identify the columns of StG that are all zero, i.e., not constraining DfG0_gc(j)
    unconstrainedDfG0_gc = (sum(StG~=0,1)==0)';
    unconstrainedDfG0_gc(boolH)=0;
    %set these corresponding group formation energies to 0
    DfG0_gc(unconstrainedDfG0_gc)=0;
    
    %identify the fractional reactant vs group contribution
    %reactantContFractionDfG0_cc = PR_St * ones(size(PR_St,2),1);
    %groupContFractionDfG0_cc = PN_St * G * ones(size(G,2),1);
    
    %identify the component contribution estimates that are unconstrained
    reactantContUnconstrainedDfG0_cc = (PR_S * unconstrainedDfG0_rc)~=0;
    groupContUnconstrainedDfG0_cc = (PN_St * G * unconstrainedDfG0_gc)~=0;
    unconstrainedDfG0_cc = (PR_S * unconstrainedDfG0_rc + PN_St * G * unconstrainedDfG0_gc)~=0;
end
   
% Calculate the uncertainty covariance matrices
epsilon = 1e-10;

[inv_SSt, ~, ~, ~] = invertProjection(S*S',epsilon);
%%zero out very small entries
inv_SSt(abs(inv_SSt)<eps)=0;
V_rc = inv_SSt;
[inv_GSGS, ~, ~, ~] = invertProjection(StG'*StG,epsilon);
%%zero out very small entries
inv_GSGS(abs(inv_GSGS)<eps)=0;
V_gc  = G*inv_GSGS*G';

diag_inv_SSt = diag(inv_SSt);
if any(diag_inv_SSt<0)
    fprintf('%s\n',['diag_inv_SSt has ' num2str(nnz(diag_inv_SSt<0)) ' negative entries. min(diag_inv_SSt) = ' num2str(min(diag_inv_SSt))])
    if min(diag_inv_SSt)>-1e-16
        diag_inv_SSt(diag_inv_SSt<0)=0;
    end
end
DfG0_rc_Uncertainty = columnVector(sqrt(MSE_rc*diag_inv_SSt));

diag_inv_GSGS = diag(inv_GSGS);
if any(diag_inv_GSGS<0)
    fprintf('%s\n',['diag_inv_GSGS has ' num2str(nnz(diag_inv_GSGS<0)) ' negative entries. min(diag_inv_GSGS) = ' num2str(min(diag_inv_GSGS))])
    if min(diag_inv_GSGS)>-1e-16
        diag_inv_GSGS(diag_inv_GSGS<0)=0;
    end
end
DfG0_gc_Uncertainty = columnVector(sqrt(MSE_gc*diag_inv_GSGS));

diag_V_gc = diag(V_gc);
if any(diag_V_gc<0)
    fprintf('%s\n',['diag_V_gc has ' num2str(nnz(diag_V_gc<0)) ' negative entries. min(diag_V_gc) = ' num2str(min(diag_V_gc))])
    if min(diag_V_gc)>-1e-16
        diag_V_gc(diag_V_gc<0)=0;
    end
end
DfG0_cc_gc_Uncertainty = columnVector(sqrt(MSE_gc*diag_V_gc));

%covariance for the metabolites with at least one group that is unconstrained by S'*G
if 0
    V_inf = spdiags(ones(mlt,1),0,mlt,mlt);
else
    V_inf = spdiags(groupContUnconstrainedDfG0_cc+0,0,mlt,mlt);
end
%assume the uncertainty is as large as the largest gc uncertainty
MSE_inf = MSE_gc;
    
diag_V_inf = diag(V_inf);
if any(diag_V_inf<0)
    fprintf('%s\n',['diag_V_inf has ' num2str(nnz(diag_V_inf<0)) ' negative entries. min(diag_V_inf) = ' num2str(min(diag_V_inf))])
end
DfG0_cc_inf_Uncertainty = columnVector(sqrt(MSE_inf*diag_V_inf));

% Calculate the weighted total of the contributions and covariances
[~, ~, ~, PN_StGGt] = invertProjection(G*StG',epsilon);
%zero out very small entries
PN_StGGt(abs(PN_StGGt)<eps)=0;

if 0
    DfG0_cc_cov = V_rc * MSE_rc + V_gc * MSE_gc + V_inf * MSE_inf;
else
    if 0
        DfG0_cc_cov = diag((((          PR_S)*columnVector(sqrt(diag(V_rc )))).^2)*MSE_rc...
            +  (((PN_St-PN_StGGt)*columnVector(sqrt(diag(V_gc )))).^2)*MSE_gc...
            +  (((      PN_StGGt)*columnVector(sqrt(diag(V_inf)))).^2)*MSE_inf);
    else
        DfG0_cc_cov =diag(((           PR_S*sqrt(diag(V_rc   ))).^2)*MSE_rc...
                       + (((PN_St-PN_StGGt)*sqrt(diag(V_gc ))).^2)*MSE_gc...
                       + (((      PN_StGGt)*sqrt(diag(V_inf))).^2)*MSE_inf);
    end
end

if any(diag(DfG0_cc_cov)<0)
    error('diag(DfG0_cc_cov) has a negative entries')
end
DfG0_cc_Uncertainty = columnVector(sqrt(diag(DfG0_cc_cov)));

% Put all the calculated data in 'solution' for the sake of debugging
if param.debug
    %reactant contribution
    solution.DfG0_rc = DfG0_rc;
    solution.PR_St = PR_S;
    solution.e_rc = e_rc;
    solution.rankS = rankS;
    solution.MSE_rc = MSE_rc;
    solution.MAE_rc = MAE_rc;
    solution.V_rc = V_rc;
    solution.DfG0_rc_Uncertainty = DfG0_rc_Uncertainty;
    solution.unconstrainedDfG0_rc = unconstrainedDfG0_rc;
    solution.reactantContUnconstrainedDfG0_cc = reactantContUnconstrainedDfG0_cc;
    
    %group contribution
    solution.DfG0_gc = DfG0_gc;
    solution.PN_St = PN_St;
    solution.e_gc = e_gc;
    solution.rankStG = rankStG;
    solution.MSE_gc = MSE_gc;
    solution.MAE_gc = MAE_gc;
    solution.e_m = e_m;
    solution.MSE_m = MSE_m;
    solution.MAE_m = MAE_m;
    solution.V_gc = V_gc;
    solution.DfG0_gc_Uncertainty = DfG0_gc_Uncertainty;
    solution.unconstrainedDfG0_gc = unconstrainedDfG0_gc;
    solution.groupContUnconstrainedDfG0_cc = groupContUnconstrainedDfG0_cc;
    
    % component contribution
    solution.DfG0_cc = DfG0_cc;
    solution.PN_StGGt = PN_StGGt;
    solution.e_cc = e_cc;
    solution.MSE_cc = MSE_cc;
    solution.MAE_cc = MAE_cc;
    solution.V_inf = V_inf;
    solution.MSE_inf = MSE_inf;
    solution.DfG0_cc_Uncertainty = DfG0_cc_Uncertainty;
    solution.DfG0_cc_gc_Uncertainty = DfG0_cc_gc_Uncertainty;
    solution.DfG0_cc_inf_Uncertainty = DfG0_cc_inf_Uncertainty;
    solution.unconstrainedDfG0_cc = unconstrainedDfG0_cc;
    
else
    solution = [];
end

% Standard metabolite Gibbs energy estimates, mapped  back to model
model.DfG0 = DfG0_cc(combinedModel.test2CombinedModelMap);
model.DfG0_Uncertainty=DfG0_cc_Uncertainty(combinedModel.test2CombinedModelMap);
if ~real(model.DfG0_Uncertainty)
    error('DfG0_Uncertainty has a complex part')
end
%note the component contribution metabolite estimates that are partially unconstrained by the group fitting process
model.unconstrainedDfG0_cc = solution.unconstrainedDfG0_cc(combinedModel.test2CombinedModelMap);

% Standard reaction Gibbs energy estimates
model.DrG0 = model.S'*model.DfG0;
if ~isfield(model,'transportRxnBool')
    model.transportRxnBool = transportReactionBool(model);
end
if isfield(model,'SConsistentRxnBool')
    bool = model.transportRxnBool | ~model.SConsistentRxnBool;
else
    bool = model.transportRxnBool | ~model.SIntRxnBool;
end
model.DrG0(bool)=0;

%map matrices back onto model
if 1
    %metabolites
    model.DfG0_cc_cov = DfG0_cc_cov(combinedModel.test2CombinedModelMap,combinedModel.test2CombinedModelMap);
    %reactions
    model.DrG0_cc_cov = model.S'*model.DfG0_cc_cov*model.S;
else
    model.V_rc=V_rc(combinedModel.test2CombinedModelMap,combinedModel.test2CombinedModelMap);
    model.V_gc=V_gc(combinedModel.test2CombinedModelMap,combinedModel.test2CombinedModelMap);
    model.V_inf=V_inf(combinedModel.test2CombinedModelMap,combinedModel.test2CombinedModelMap);
    model.PR_S=PR_S(combinedModel.test2CombinedModelMap,combinedModel.test2CombinedModelMap);
    model.PN_St=PN_St(combinedModel.test2CombinedModelMap,combinedModel.test2CombinedModelMap);
    model.PN_StGGt=PN_StGGt(combinedModel.test2CombinedModelMap,combinedModel.test2CombinedModelMap);
    model.DrG0_cc_cov =   model.S'*(...
                      ((diag(                model.PR_S)*sqrt(diag(model.V_rc ))).^2)*MSE_rc...
                    + ((diag(model.PN_St-model.PN_StGGt)*sqrt(diag(model.V_gc ))).^2)*MSE_gc...
                    + ((diag(            model.PN_StGGt)*sqrt(diag(model.V_inf))).^2)*MSE_inf...
                    )*model.S;
end


%zero uncertainty for transport or exchange reactions
diag_DrG0_cc_cov = diag(model.DrG0_cc_cov);
diag_DrG0_cc_cov(bool)=0;
if any(diag_DrG0_cc_cov<0)
    if norm(diag_DrG0_cc_cov(diag_DrG0_cc_cov<0))<eps
        diag_DrG0_cc_cov(diag_DrG0_cc_cov<0)=0;
    else
        error('diag(model.S''*model.DfG0_cov*model.S) has large negative entries')
    end
end         


model.DrG0_Uncertainty = columnVector(sqrt(diag(model.DrG0_cc_cov)));
if ~real(model.DrG0_Uncertainty)
    error('DrG0_Uncertainty has a complex part')
end

%note the component contribution reaction estimates that are partially unconstrained by the group fitting process
model.unconstrainedDrG0_cc = (model.S'*model.unconstrainedDfG0_cc)~=0;
end

function p = compareEstimate(model, data, request)
% Training S and target D refer to the same aligned chemical states.
S = data.S;
y = data.DrG0(:);
map = data.test2CombinedModelMap(:);
n = size(S, 1);
D = sparse(map, 1:numel(map), 1, n, numel(map)) * model.S;
if numel(y) ~= size(S, 2) || size(data.G, 1) ~= n || ...
        any(~isfinite([nonzeros(S); nonzeros(D); nonzeros(data.G)]))
    error('COBRA:componentContribution:Alignment', 'Check stoichiometry, groups and training response.');
end
p.estimator = string(request.estimator);
p.representation = string(request.representation);
p.evidenceID = string(request.evidenceID);
p.reference = "";
if isfield(request, 'reference')
    p.reference = string(request.reference);
end
p.units = 'kJ/mol';
p.mets = model.mets(:);
p.rxns = model.rxns(:);
p.equations = model.S;
p.mask = false(size(D, 2), 1);
if isfield(model, 'transportRxnBool')
    p.mask = logical(model.transportRxnBool(:));
else
    p.mask = transportReactionBool(model);
    p.mask = p.mask(:);
end
if isfield(model, 'SConsistentRxnBool')
    p.mask = p.mask | ~model.SConsistentRxnBool(:);
elseif isfield(model, 'SIntRxnBool')
    p.mask = p.mask | ~model.SIntRxnBool(:);
else
    internal = findSExRxnInd(model);
    p.mask = p.mask | ~internal.SIntRxnBool(:);
end
missing = false(n, 1);
if isfield(data, 'groupDecomposableBool')
    missing = ~data.groupDecomposableBool(:);
end
G = data.G;
mapMissing = false(n, 1);
if p.representation ~= "fragments"
    if ~ismember(p.representation, ["bonds", "moieties", "fragments+bonds", "fragments+moieties"]) ...
            || p.estimator ~= "bayesianRidge"
        error('COBRA:componentContribution:Representation', 'Invalid estimator and representation pair.');
    end
    mapMissing(:) = true;
    if isfield(request, 'mapping') && request.mapping.verified
        mapping = request.mapping;
        [known, location] = ismember(data.mets(:), mapping.mets(:));
        mapMissing(known) = ~mapping.available(location(known));
        if endsWith(p.representation, "moieties")
            inventory = mapping.moieties;
        else
            inventory = mapping.bonds;
        end
        aligned = sparse(n, size(inventory, 2));
        aligned(known, :) = inventory(location(known), :);
        if startsWith(p.representation, "fragments+")
            G = [G aligned];
        else
            G = aligned;
            missing(:) = false;
        end
    end
end
missing = missing | mapMissing;
p.retained = isfinite(y) & ~any(S(missing, :) ~= 0, 1)' & any(S ~= 0, 1)';
p.referenceDimensions = 0;
% A signed bond change cannot determine the conserved part of an absolute
% formation energy. Provide nuisance coordinates only for directions with
% actual formation observations. Their mapped reaction columns vanish.
if isfield(request, 'formationRows') && any(request.formationRows(:) & p.retained) && ...
        ismember(p.representation, ["moieties", "bonds"]) && exist('mapping', 'var') ...
        && isfield(mapping, 'trainingStoichiometry')
    validRows = find(~missing);
    observed = S(validRows, request.formationRows(:) & p.retained);
    N = mapping.trainingStoichiometry(location(validRows), :);
    conserved = null(full(N'));
    anchored = orth(conserved' * full(observed));
    offset = conserved * anchored;
    if norm(N' * offset, inf) > 1e-10
        error('COBRA:componentContribution:Reference', 'Nonconserving formation reference.');
    end
    p.referenceDimensions = size(offset, 2);
    G = [G sparse(validRows, 1:numel(validRows), 1, n, numel(validRows)) * offset];
end
p.status = repmat("ok", size(D, 2), 1);
p.status(any(D(missing, :) ~= 0, 1)) = "missingStructure";
if isfield(data, 'groupStatus')
    p.status(any(D(strcmp(data.groupStatus, 'ambiguousIdentity'), :) ~= 0, 1)) = "missingIdentity";
end
p.status(any(D(mapMissing, :) ~= 0, 1)) = "unresolvedMap";
p.status(p.mask) = "masked";
S = S(:, p.retained);
y = y(p.retained);
X = S' * G;
Z = D' * G;
% Retain unsupported directions in the posterior. They must be excluded from design.
empty = full(max(abs(Z), [], 2)) <= 1e-12;
if isempty(Z)
    empty = true(size(D, 2), 1);
end
p.status(empty & p.status == "ok") = "zeroChange";
p.support = false(size(p.status));
p.converged = false;
p.iterations = 0;
p.alpha = NaN;
p.lambda = NaN;
p.chemical = nan(size(p.status));
p.fittedSD = p.chemical;
p.predictiveSD = p.chemical;
p.factor = [];
p.transformed = p.chemical;
if ~ismember(p.estimator, ["bayesianRidge", "componentContribution"])
    error('COBRA:componentContribution:Estimator', 'Unknown estimator.');
end
if isempty(y)
    p.status(p.status == "ok") = "fitFailed";
    return
end
% Economy decomposition on active columns only. Preserve the orthogonal
% complement explicitly for the prior, including target-only columns.
active = any(X, 1);
[U, L, V] = svd(full(X(:, active)), 'econ');
s = reshape(diag(L), [], 1);
p.rankTolerance = max(size(X)) * eps(max([s; 0]));
keep = s > p.rankTolerance;
s = s(keep);
U = U(:, keep);
V = V(:, keep);
p.rank = numel(s);
projected = Z(:, active) * V;
residual = Z(:, active) - projected * V';
p.projectionResidual = sqrt(sum(residual.^2, 2) + sum(Z(:, ~active).^2, 2));
outside = p.projectionResidual > 1e-9 * max(1, sqrt(sum(Z.^2, 2)));
p.status(outside & p.status == "ok") = "extrapolated";
p.status(outside & sum(projected.^2, 2) < 1e-20 & ~p.mask & p.status == "extrapolated") = "unsupportedChange";
if p.estimator == "bayesianRidge"
    fitted = ridgeEstimate(p, request, U, s, V, y, G, active, map, 1);
    % Formation offsets can be orders of magnitude larger than the reaction
    % effects. Check a second scale for a competing evidence maximum only
    % when the separate conserved reference coordinates are present.
    if p.referenceDimensions > 0
        second = ridgeEstimate(p, request, U, s, V, y, G, active, map, 1 / max(1, mean(y.^2)));
        scores = [fitted.logEvidence second.logEvidence];
        if scores(2) > scores(1)
            fitted = second;
        end
        fitted.referenceEvidence = scores;
    end
    p = fitted;
else
    p = componentEstimate(p, request, S, G, y, data.groups, map, U, s, V, active);
end
if ~p.converged
    p.status(ismember(p.status, ["ok", "extrapolated", "unsupportedChange"])) = "fitFailed";
    return
end
p.factor = model.S' * p.speciesFactor;
p.chemical = model.S' * p.speciesMean;
p.fittedSD = sqrt(sum(p.factor.^2, 2));
p.predictiveSD = sqrt(p.fittedSD.^2 + 1 / p.alpha);
p.support = p.status == "ok";
p.chemical(~p.support) = NaN;
withhold = ~ismember(p.status, ["ok", "extrapolated", "unsupportedChange"]);
p.fittedSD(withhold) = NaN;
p.predictiveSD(withhold) = NaN;
p = applyConditions(p, request, model.S);
if isfield(request, 'printLevel') && request.printLevel > 0
    fprintf('%s %s, %d/%d supported reactions.\n', p.estimator, p.representation, nnz(p.support), numel(p.support));
end
end

function p = ridgeEstimate(p, request, U, s, V, y, G, active, map, lambda)
% Evidence maximisation with the zero-intercept Bayesian ridge hyperpriors.
limit = 300;
if isfield(request, 'maxIterations')
    limit = min(limit, request.maxIterations);
end
alpha = 1 / (var(y, 1) + eps);
p.logEvidence = -Inf;
p.initialLambda = lambda;
uy = U' * y;
previous = zeros(size(V, 1), 1);
if isempty(s)
    p.coefficients = zeros(size(G, 2), 1);
    p.speciesMean = zeros(numel(map), 1);
    p.speciesFactor = G(map, :);
    p.alpha = (numel(y) + 2e-6) / (y' * y + 2e-6);
    p.lambda = 1;
    p.converged = true;
    p.uncertaintyModel = 'prior only';
    return
end
for step = 1:limit
    variance = 1 ./ (lambda + alpha * s.^2);
    b = V * ((alpha * s .* variance) .* uy);
    effective = sum(alpha * s.^2 .* variance);
    residual = y - U * (s .* (V' * b));
    lambda = (effective + 2e-6) / (b' * b + 2e-6);
    alpha = (numel(y) - effective + 2e-6) / (residual' * residual + 2e-6);
    p.iterations = step;
    if any(~isfinite([alpha lambda])) || min(alpha, lambda) <= 0
        return
    end
    if step > 1 && norm(b - previous, 1) < 1e-6
        p.converged = true;
        break
    end
    previous = b;
end
if ~p.converged
    return
end
p.alpha = alpha;
p.lambda = lambda;
variance = 1 ./ (lambda + alpha * s.^2);
p.coefficients = zeros(size(G, 2), 1);
p.coefficients(active) = V * (alpha * s .* variance .* uy);
p.speciesMean = G(map, :) * p.coefficients;
residual = y - U * (s .* (V' * p.coefficients(active)));
% Log marginal likelihood, dropping constants common to both starts.
p.logEvidence = (numel(y) * log(alpha) - sum(log1p(alpha/lambda * s.^2)) - ...
    alpha * (residual' * residual) - lambda * sum(p.coefficients.^2))/2 + ...
    1e-6 * (log(alpha) + log(lambda) - alpha - lambda);
% Symmetric square root acts on the entire joint descriptor matrix.
% Unseen directions keep prior variance 1/lambda, including in joint fits.
prior = 1 / sqrt(lambda);
p.speciesFactor = G(map, :) * prior;
p.speciesFactor(:, active) = p.speciesFactor(:, active) + ...
    ((G(map, active) * V) .* (sqrt(variance)' - prior)) * V';
p.uncertaintyModel = 'Bayesian coefficient posterior';
end

function p = componentEstimate(p, request, S, G, y, labels, map, U, s, V, active)
% Apply the reactant projector on the training rows only. Do not construct a
% genome-wide species or reaction covariance matrix.
rows = any(S, 2);
[Q, L, R] = svd(full(S(rows, :)), 'econ');
sigma = reshape(diag(L), [], 1);
keep = sigma > max(size(S)) * eps(max([sigma; 0]));
Q = Q(:, keep);
R = R(:, keep);
sigma = sigma(keep);
V(strcmp(labels(active), '[H+]'), :) = 0;
groupMap = (G(:, active) * V) ./ s';
dof = numel(y) - nnz(keep);
if isfield(request, 'observationError')
    E = request.observationError;
    if size(E, 1) ~= numel(p.retained) || ~isreal(E) || any(~isfinite(nonzeros(E)))
        error('COBRA:componentContribution:ObservationError', 'Invalid error factor.');
    end
    E = E(p.retained, :);
    p.uncertaintyModel = 'supplied observation factor';
elseif dof > 0
    noise = norm(y - R * (R' * y)) / sqrt(dof);
    E = speye(numel(y)) * noise;
    p.uncertaintyModel = 'homoscedastic training residuals';
    p.alpha = 1 / noise^2;
else
    return
end
% Both terms share the same errors. A separate noise model is needed for
% predictive SD when a general observation covariance is supplied.
responses = [y E];
values = groupMap * (U' * responses);
values(rows, :) = values(rows, :) + Q * ((R' * responses) ./ sigma - Q' * values(rows, :));
p.speciesMean = values(map, 1);
p.speciesFactor = values(map, 2:end);
p.converged = true;
p.reactantRank = nnz(keep);
p.independentSpeciesSD = sqrt(sum(p.speciesFactor.^2, 2));
p.independenceAssumption = 'Diagonal sensitivity only, shared errors retained for design';
end

function p = applyConditions(p, request, S)
p.correctionStatus = repmat("missingCorrection", size(p.status));
p.correction = nan(size(p.status));
p.transformedSD = p.correction;
if ~isfield(request, 'conditions')
    return
end
c = request.conditions;
p.conditions = c;
if ~all(isfield(c, {'temperature', 'referenceTemperature', 'pH', 'ionicStrength', ...
        'magnesium', 'solvent', 'pseudoisomers'})) || ~strcmp(c.magnesium, 'excluded') || ...
        ~strcmp(c.solvent, 'water') || c.ionicStrength < 0 || c.temperature <= 0 || ...
        c.referenceTemperature <= 0 || numel(c.pseudoisomers) ~= size(S, 1)
    return
end
energy = p.chemical;
ratio = c.temperature / c.referenceTemperature;
if ratio ~= 1
    if ~all(isfield(c, {'enthalpy', 'validRange'})) || numel(c.enthalpy) ~= numel(energy) || ...
            c.temperature < c.validRange(1) || c.temperature > c.validRange(2)
        return
    end
    energy = ratio * energy + (1 - ratio) * c.enthalpy(:);
end
offset = nan(size(S, 1), 1);
for i = 1:numel(offset)
    species = c.pseudoisomers{i};
    if ~isempty(species) && size(species, 2) == 3 && all(isfinite(species), 'all')
        correction = Transform(species, c.pH, c.ionicStrength, c.temperature);
        if isscalar(correction) && isfinite(correction)
            offset(i) = correction;
        end
    end
end
invalid = any(S(~isfinite(offset), :) ~= 0, 1)';
offset(~isfinite(offset)) = 0;
p.correction = S' * offset;
p.correction(invalid) = NaN;
p.transformed = energy + p.correction;
valid = isfinite(p.transformed);
p.transformedSD(valid) = ratio * p.fittedSD(valid);
p.correctionStatus(valid) = "appliedOnce";
end
