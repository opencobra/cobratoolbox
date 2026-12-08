function [model] = checkModelProperties(model, printLevel)
% calculates various generic properties of a model, not specific to any
% biochemistry
%
% USAGE:
%
%    model = checkModelProperties(model, printLevel)
%
% INPUT:
%    model:         COBRA model structure with at least the fields:
%
%                     * .S - `m` x `n` stoichiometric matrix
%                     * .mets - `m` x 1 cell array of metabolite identifiers
%                     * .rxns - `n` x 1 cell array of reaction identifiers
%                     * .lb - `n` x 1 lower bounds on reaction flux
%                     * .ub - `n` x 1 upper bounds on reaction flux
%
%                   Read and reused if already present, otherwise computed and
%                   added to the output `model` (see OUTPUT below):
%
%                     * .SIntRxnBool - `n` x 1 boolean of reactions heuristically thought to be internal (non-exchange) reactions
%                     * .SIntMetBool - `m` x 1 boolean of metabolites heuristically thought to be involved only in internal reactions
%                     * .fluxConsistentMetBool - `m` x 1 boolean vector indicating flux consistent `mets`
%                     * .fluxConsistentRxnBool - `n` x 1 boolean vector indicating flux consistent `rxns`
%
%                   Only read (and, if so, overwritten) within the coefficient
%                   scaling branch, which is disabled by default:
%
%                     * .b - `m` x 1 right hand side vector of `S*v = b`
%                     * .c - `n` x 1 linear objective coefficient vector
%
% OPTIONAL INPUT:
%    printLevel:    verbose level, silent if 0 (default 1)
%
% OUTPUT:
%    model:         the input `model`, augmented with the following fields:
%
%                     * .rankFRvanilla - rank of `[F R]`, when using all rows and cols (`F`/`R` are the negative/positive parts of `model.S`)
%                     * .rankFRVvanilla - rank of `[F;R]`, when using all rows and cols
%                     * .SIntRxnBool - `n` x 1 boolean of reactions heuristically thought to be internal (non-exchange) reactions
%                     * .SIntMetBool - `m` x 1 boolean of metabolites heuristically thought to be involved only in internal reactions
%                     * .SIntRxnBool_findSExRxnInd - `n` x 1 copy of `.SIntRxnBool` as first returned by `findSExRxnInd`, kept for
%                       comparison against any later stoichiometric-consistency-based refinement of `.SIntRxnBool`
%                     * .leakMetBool - `m` x 1 boolean of metabolites in a positive leakage mode
%                     * .leakRxnBool - `n` x 1 boolean of reactions exclusively involved in a positive leakage mode
%                     * .siphonMetBool - `m` x 1 boolean of metabolites in a negative leakage mode
%                     * .siphonRxnBool - `n` x 1 boolean of reactions exclusively involved in a negative leakage mode
%                     * .SConsistentMetBool - `m` x 1 boolean vector indicating stoichiometrically consistent `mets`
%                     * .SConsistentRxnBool - `n` x 1 boolean vector indicating stoichiometrically consistent `rxns`
%                       (read and reused if both are already present with these sizes: findStoichConsistentSubset
%                       is then not called, which matters on whole-body models where it does not finish in hours;
%                       .SInConsistentMetBool and .SInConsistentRxnBool are then set to their complements)
%                     * .checkModelPropertiesTiming - struct array, one element per step in call order, with fields
%                       step, seconds, rssBeforeBytes and rssAfterBytes (VmRSS from /proc/self/status, NaN where
%                       unavailable); a step skipped because its result was supplied has seconds 0 and a step name
%                       ending in ' (skipped)'
%                     * .SInConsistentMetBool - `m` x 1 boolean vector indicating stoichiometrically inconsistent `mets`
%                     * .SInConsistentRxnBool - `n` x 1 boolean vector indicating stoichiometrically inconsistent `rxns`
%                     * .fluxConsistentMetBool - `m` x 1 boolean vector indicating flux consistent `mets`
%                     * .fluxConsistentRxnBool - `n` x 1 boolean vector indicating flux consistent `rxns`
%                     * .thermoFluxConsistentMetBool - `m` x 1 boolean vector indicating thermodynamically flux consistent `mets`
%                     * .thermoFluxConsistentRxnBool - `n` x 1 boolean vector indicating thermodynamically flux consistent `rxns`
%                     * .thermoFwdFluxConsistentRxnBool - `n` x 1 boolean vector indicating forward thermodynamically flux consistent `rxns`
%                     * .thermoRevFluxConsistentRxnBool - `n` x 1 boolean vector indicating reverse thermodynamically flux consistent `rxns`
%                     * .FRrows - `m` x 1 boolean of rows of `[F R]` that are nonzero, unique upto positive scaling and
%                       part of the maximal conservation vector, selecting the subset of `mets` used for rank analysis
%                     * .FRVcols - `n` x 1 boolean of cols of `[F;R]` that are nonzero, unique upto positive scaling and
%                       part of the maximal conservation vector, selecting the subset of `rxns` used for rank analysis
%                     * .FRnonZeroRowBool1 - `m` x 1 boolean of rows of `[F,R]` that are nonzero, on the first (`checkTrivial`) pass
%                     * .FRnonZeroColBool1 - `n` x 1 boolean of cols of `[F;R]` that are nonzero, on the first (`checkTrivial`) pass
%                     * .FRuniqueRowBool - `m` x 1 boolean of rows of `[F,R]` that are unique upto scalar multiplication
%                     * .FRuniqueColBool - `n` x 1 boolean of cols of `[F;R]` that are unique upto scalar multiplication
%                     * .FRnonZeroRowBool - `m` x 1 boolean of rows of `[F,R]` that are nonzero, for the final subset of `mets`/`rxns`
%                     * .FRnonZeroColBool - `n` x 1 boolean of cols of `[F;R]` that are nonzero, for the final subset of `mets`/`rxns`
%                     * .largestConnectedRowsFRBool - `m` x 1 boolean, currently set to true for all `mets` (connectedness test bypassed)
%                     * .largestConnectedColsFRVBool - `n` x 1 boolean, currently set to true for all `rxns` (connectedness test bypassed)
%                     * .Fr - the forward half of `model.S`, restricted to `.FRrows` and `.FRVcols`
%                     * .Rr - the reverse half of `model.S`, restricted to `.FRrows` and `.FRVcols`
%                     * .Fc - same restricted forward half of `model.S` as `.Fr`, used for the column-rank computation
%                     * .Rc - same restricted reverse half of `model.S` as `.Rr`, used for the column-rank computation
%                     * .rankFR - rank of `[Fr Rr]`, i.e. `[F R]` restricted to `.FRrows`
%                     * .rankFRV - rank of `[Fc;Rc]`, i.e. `[F;R]` restricted to `.FRVcols`
%                     * .FRp - row permutation returned by `getRankLUSOL` for `[Fr Rr]`
%                     * .FRq - column permutation returned by `getRankLUSOL` for `[Fr Rr]`
%                     * .FRVp - row permutation returned by `getRankLUSOL` for `[Fc;Rc]`
%                     * .FRVq - column permutation returned by `getRankLUSOL` for `[Fc;Rc]`
%                     * .FRirows - `m` x 1 boolean of rows of `[Fr Rr]` that are independent
%                     * .FRdrows - `m` x 1 boolean of rows of `[Fr Rr]` that are dependent
%                     * .FRVicols - `n` x 1 boolean of cols of `[Fc;Rc]` that are independent
%                     * .FRVdcols - `n` x 1 boolean of cols of `[Fc;Rc]` that are dependent
%                     * .FRrowRankDeficiency - number of dependent rows of `[Fr Rr]` (`nnz(.FRrows) - .rankFR`)
%                     * .FRcolRankDeficiency - number of dependent cols of `[Fc;Rc]` (`nnz(.FRVcols) - .rankFRV`)
%                     * .FRW - (only if `.FRrowRankDeficiency > 0`) sparse matrix expressing each dependent row of `[F R]`
%                       as a linear combination of the independent rows
%                     * .FRwrows - `m` x 1 boolean (only if `.FRrowRankDeficiency > 0`) of independent rows that other rows
%                       amongst `.FRdrows` depend on
%                     * .FRVW - (only if `.FRcolRankDeficiency > 0`) sparse matrix expressing each dependent col of `[F;R]`
%                       as a linear combination of the independent cols
%                     * .FRVwcols - `n` x 1 boolean (only if `.FRcolRankDeficiency > 0`) of independent cols that other cols depend on
%                     * .Frb - forward half of the bilinear decomposition of `Fr - Rr` (only set if the `if 0` debug branch is enabled)
%                     * .Rrb - reverse half of the bilinear decomposition of `Fr - Rr` (only set if the `if 0` debug branch is enabled)
%                     * .rankBilinearFrRr - rank of `[Frb Rrb]` (only set if the `if 0` debug branch is enabled)
%                     * .rankS - rank of `model.S`
%                     * .maxSij - maximum magnitude stoichiometric coefficient in `model.S` (0 if `model.S` has no nonzero)
%                     * .minSij - minimum nonzero magnitude stoichiometric coefficient in `model.S` (0 if `model.S` has no nonzero)

% .. Author: - Ronan Fleming 2015 - 2022
% .. Please cite:
% Fleming RMT, Vlassis N, Thiele I, Saunders MA. 
% Conditions for duality between fluxes and concentrations in biochemical networks. 
% Journal of Theoretical Biology. 2016 Nov 21;409:1–10. 
% AND
% Fleming RMT, Haraldsdottir HS, Le HM, Vuong PT, Hankemeier T, Thiele I. 
% Cardinality optimisation in constraint-based modelling: Application to human metabolism, 2022 (submitted).


if ~exist('printLevel','var')
    printLevel=1;
end
fprintf('\n');

%check for duplicates or empty vectors in [F,R] and [F+R] or 
checkTrivial=0;

% scaling of stoichiometric matrix may be necessary when badly scaled, off
% by default
scaling='none';
% scaling='gmscal';
% scaling='minimumCoefficient';
switch scaling
    case 'minimumCoefficient'
        %rescale stoichiometric coefficients
        A=abs(model.S);
        minCoefficient=min(min(A(model.S~=0)));
        model.S=model.S*(1000/minCoefficient);
        model.lb=model.lb*(1000/minCoefficient);
        model.ub=model.ub*(1000/minCoefficient);
    case 'gmscal'
        % geometric mean scaling
        [cscale,rscale] = gmscal(model.S,0,0.9);

        % model.S =diag(rscale)*model.S*diag(cscale);
        % model.b =diag(rscale)*model.b;
        % model.lb=diag(cscale)*model.lb;
        % model.ub=diag(cscale)*model.ub;
        % model.c =diag(cscale)*model.c;

        % only scale columns
        model.S =model.S*diag(cscale);
        model.b =model.b;
        model.lb=diag(cscale)*model.lb;
        model.ub=diag(cscale)*model.ub;
        model.c =diag(cscale)*model.c;
end

[nMet,nRxn]=size(model.S);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%vanilla forward and reverse half stoichiometric matrices
F       = -model.S;
F(F<0)  =    0;
R       =  model.S;
R(R<0)  =    0;

% step timing (variationalKinetics feature 090, FR-011): seconds and resident memory per step
stepTiming = struct('step', {}, 'seconds', {}, 'rssBeforeBytes', {}, 'rssAfterBytes', {});

%vanilla ranks
[tStep, rssStep] = localStepStart();
[rankFRvanilla,~,~]      = getRankLUSOL([F R]);
model.rankFRvanilla=rankFRvanilla;      %rank of [F R], when using all rows
[rankFRVvanilla,~,~]     = getRankLUSOL([F;R]);
model.rankFRVvanilla=rankFRVvanilla;    %rank of [F;R], when using all cols
stepTiming = localStepEnd(stepTiming, 'rankFRvanilla', tStep, rssStep);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

[tStep, rssStep] = localStepStart();
if ~isfield(model,'SIntRxnBool')  || ~isfield(model,'SIntMetBool')
    %finds the reactions in the model which export/import from the model
    %boundary i.e. mass unbalanced reactions
    %e.g. Exchange reactions
    %     Demand reactions
    %     Sink reactions
    model = findSExRxnInd(model);
else
    if length(model.SIntMetBool)~=size(model.S,1) || length(model.SIntRxnBool)~=size(model.S,2)
        model = findSExRxnInd(model);
    end
end
model.SIntRxnBool_findSExRxnInd=model.SIntRxnBool;
stepTiming = localStepEnd(stepTiming, 'findSExRxnInd', tStep, rssStep);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Find leakage or siphons in heuristically internal part using the bounds given with the model
fprintf('%s\n',' -- findMassLeaksAndSiphons START ---');
leakParams.epsilon=getCobraSolverParams('LP', 'feasTol')*10;
leakParams.eta = getCobraSolverParams('LP', 'feasTol')*10;
leakParams.method='dc';
modelBoundsFlag=1;
[tStep, rssStep] = localStepStart();
[leakMetBool,leakRxnBool,siphonMetBool,siphonRxnBool,leakY,siphonY,statp,statn]...
    = findMassLeaksAndSiphons(model,model.SIntMetBool,model.SIntRxnBool,modelBoundsFlag,leakParams,printLevel);
stepTiming = localStepEnd(stepTiming, 'findMassLeaksAndSiphons', tStep, rssStep);
model.leakMetBool=leakMetBool;
model.leakRxnBool=leakRxnBool;
model.siphonMetBool=siphonMetBool;
model.siphonRxnBool=siphonRxnBool;
% model.leakY=leakY;
% model.siphonY=siphonY;
% model.statp=statp;
% model.statn=statn;
fprintf('%s\n\n',' -- findMassLeaksAndSiphons END ---');
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%this is the version for the subsequent cardinality optimisation paper
massBalanceCheck=1;
%fileName=model.modelID;
% Reuse a supplied stoichiometric consistency result (variationalKinetics feature 090, FR-018), as is
% done above for SIntRxnBool and below for the flux consistency fields: findStoichConsistentSubset does
% not finish in hours on a whole-body model whose consistency is already certified.
[tStep, rssStep] = localStepStart();
if isfield(model,'SConsistentMetBool') && isfield(model,'SConsistentRxnBool') ...
        && numel(model.SConsistentMetBool)==nMet && numel(model.SConsistentRxnBool)==nRxn
    model.SConsistentMetBool = logical(model.SConsistentMetBool(:));
    model.SConsistentRxnBool = logical(model.SConsistentRxnBool(:));
    model.SInConsistentMetBool = ~model.SConsistentMetBool;
    model.SInConsistentRxnBool = ~model.SConsistentRxnBool;
    stepTiming = localStepEnd(stepTiming, 'findStoichConsistentSubset (skipped)', tStep, rssStep, true);
    if printLevel>0
        fprintf('%s\n','checkModelProperties: reusing the supplied SConsistentMetBool and SConsistentRxnBool; findStoichConsistentSubset not called.')
    end
else
[SConsistentMetBool,SConsistentRxnBool,SInConsistentMetBool,SInConsistentRxnBool,unknownSConsistencyMetBool,unknownSConsistencyRxnBool,model]=...
    findStoichConsistentSubset(model,massBalanceCheck,printLevel);%,fileName,epsilon)
    stepTiming = localStepEnd(stepTiming, 'findStoichConsistentSubset', tStep, rssStep);
end
%assumes that all stoichiometrically inconsistent reactions are exchange reactions
%model.SIntRxnBool = model.SIntRxnBool & model.SConsistentRxnBool;
%model.SIntMetBool = model.SIntMetBool & model.SConsistentMetBool;

if printLevel>0
    fprintf('%u%s\n',nnz(~model.SIntRxnBool),' exchange reactions (imbalanced elementally, or involves a stoichiometrically inconsistent molecular species)')
    for i=1:nRxn
        if ~model.SIntRxnBool(i) && model.SIntRxnBool_findSExRxnInd(i)
            fprintf('%s%s\n',model.rxns{i},': deemed an exchange reaction')
        end
    end
    fprintf('---------\n')
end

if any(~model.SIntMetBool) & printLevel>0
    fprintf('%u%s\n',nnz(~model.SIntMetBool),' rows of S only involved in exchange reactions')
    for i=1:nMet
        if ~model.SIntMetBool(i)
            fprintf('%s%s\n',model.mets{i}',': deemed a molecular species only involved in exchange reactions')
        end
    end
    fprintf('---------\n')
end

if checkTrivial
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    %metBool1=(model.SConsistentMetBool | ~model.SIntMetBool); %incorrect to
    %include mets that are only exchanged
    metBool1=model.SConsistentMetBool;
    rxnBool1=(model.SConsistentRxnBool | ~model.SIntRxnBool);
    
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    %find rows that are not all zero when a subset of reactions omitted
    A1=[F(:,rxnBool1) R(:,rxnBool1)];
    model.FRnonZeroRowBool1 = any(A1,2);
    
    %find cols that are not all zero when a subset of metabolites omitted
    A1=[F(metBool1,:); R(metBool1,:)];
    model.FRnonZeroColBool1 = any(A1,1)';
    
    %only report for the consistent rows
    if any(~model.FRnonZeroRowBool1 & metBool1) & printLevel>0
        fprintf('%u%s\n',nnz(~model.FRnonZeroRowBool1 & metBool1),' zero rows of [F,R]')
        for i=1:nMet
            if ~model.FRnonZeroRowBool1(i) && metBool1(i)
                fprintf('%s%s\n',model.mets{i},': is a zero row of [F,R]')
            end
        end
        fprintf('\n')
    end
    
    %only report for the consistent cols
    if any(~model.FRnonZeroColBool1 & rxnBool1) && 0
        fprintf('%u%s\n',nnz(~model.FRnonZeroColBool1 & rxnBool1),' zero cols of consistent [F;R]')
        for i=1:nRxn
            if ~model.FRnonZeroColBool1(i) && rxnBool1(i)
                fprintf('%s%s\n',model.rxns{i},': is a zero col of consistent [F;R]')
            end
        end
        fprintf('\n')
    end
    
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    A=[F,R];%depends on the direction of reaction
    
    %detect the rows of A that are identical upto scalar multiplication
    %divide each row by the sum of each row.
    sumA2            = sum(A,2);
    sumA2(sumA2==0) = 1;
    normalA2          = diag(1./sumA2)*A;
    
    %get unique rows, but do not change the order
    % [C,IA,IC] = unique(A,'rows') also returns index vectors IA and IC such
    % that C = A(IA,:) and A = C(IC,:).
    [uniqueRowsA,IA,IC] = unique(normalA2,'rows','stable');
    model.FRuniqueRowBool=zeros(nMet,1);
    model.FRuniqueRowBool(IA)=1;
    
    if any(~model.FRuniqueRowBool & metBool1) & printLevel>0
        fprintf('%u%s\n',nnz(~model.FRuniqueRowBool & metBool1),' non-unique rows of stoich consistent [F,R]')
        for i=1:nMet
            if ~model.FRuniqueRowBool(i) && metBool1(i)
                fprintf('%s%s\n',model.mets{i},': not unique row of stoich consistent [F,R]')
            end
        end
        fprintf('\n')
    end
    
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    A=F+R;%invariant to direction of reaction
    
    %detect the cols of A that are identical upto scalar multiplication
    %divide each col by the sum of each row.
    sumA1          = sum(A,1);
    sumA1(sumA1==0)  = 1;
    normalA1          = A*diag(1./sumA1);
    
    %get unique cols, but do not change the order
    % [C,IA,IC] = unique(A,'rows') also returns index vectors IA and IC such
    % that C = A(IA,:) and A = C(IC,:).
    [uniqueColsA,IA,IC] = unique(normalA1','rows','stable');
    model.FRuniqueColBool=zeros(nRxn,1);
    model.FRuniqueColBool(IA)=1;
    
    if any(~model.FRuniqueColBool & rxnBool1) & printLevel>0
        fprintf('%u%s\n',nnz(~model.FRuniqueColBool & rxnBool1),' non-unique cols of stoich consistent [F;R]')
        for i=1:nRxn
            if ~model.FRuniqueColBool(i) && rxnBool1(i)
                fprintf('%s%s\n',model.rxns{i},': not unique col of stoich consistent [F;R]')
            end
        end
    end
else
    model.FRnonZeroRowBool1=true(nMet,1);
    model.FRuniqueRowBool=true(nMet,1);
    model.FRnonZeroColBool1=true(nRxn,1);
    model.FRuniqueColBool=true(nRxn,1);
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
if printLevel>0
    fprintf('\n%s\n','Diagnostics on size of boolean vectors for rows:')
    fprintf('%s%u\n','SIntMetBool:                 ',nnz(model.SIntMetBool))
    fprintf('%s%u\n','SConsistentMetBool:          ',nnz(model.SConsistentMetBool))
    fprintf('%s%u\n','FRnonZeroRowBool1:               ',nnz(model.FRnonZeroRowBool1))
    fprintf('%s%u\n','FRuniqueRowBool:               ',nnz(model.FRuniqueRowBool))


    fprintf('\n%s\n','Diagnostics on size of boolean vectors for cols:')
    fprintf('%s%u\n','SIntRxnBool:                 ',nnz(model.SIntRxnBool))
    fprintf('%s%u\n','SConsistentRxnBool:          ',nnz(model.SConsistentRxnBool))
    fprintf('%s%u\n','FRnonzeroColBool:               ',nnz(model.FRnonZeroColBool1))
    fprintf('%s%u\n','FRuniqueColBool:               ',nnz(model.FRuniqueColBool))
    fprintf('\n')
end

if ~isempty(find(strcmp(model.mets(~model.SConsistentMetBool),'h[c]')))
    warning('h[c] is one of the inconsistent molecules')
end

%check to make sure booleans are correct
if nnz(model.SConsistentRxnBool & ~model.SIntRxnBool)~=0
    error('No exchange reaction should be stoichiometrically consistent')
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
metBool2=model.SConsistentMetBool & model.FRuniqueRowBool & model.FRnonZeroRowBool1;

% rxnBool2=(model.SConsistentRxnBool | ~model.SIntRxnBool);
rxnBool2=(model.SConsistentRxnBool | ~model.SIntRxnBool) & model.FRuniqueColBool;

% the uniqueness check has to be done before flux consistency since some
% models have a forward and backward reaction in separately, but these are
% the same reaction when both considered reversible.

% from the unique exchange reactions, and the subset of the unique non-exchange
% reactions that form a matrix with stoichiometrically consistent rows,
% check for reactions that are also flux consistent, with all reactions
% reversible
modelRev.S = model.S(metBool2,rxnBool2);

% infinite bounds may be necessary when stoichiometric matrix is badly
% scaled, in that case the minimum flux required (epsilon) is set to 1, the
% default lower and upper bounds are {-1000, 1000}, with epsilon getCobraSolverParams('LP', 'feasTol')*100,
% as that is two orders of magnitude higher than the typical feasibility
% tolerance for volation of mass balance constraints.
fluxConsistencyBounds='reconstruction';
switch fluxConsistencyBounds
    case 'aThousand'
        %use all reactions reversible
        modelRev.lb=-1000*ones(size(modelRev.S,2),1);
        modelRev.ub= 1000*ones(size(modelRev.S,2),1);
    case 'infinity'
        %use all reactions reversible
        modelRev.lb=-inf*ones(size(modelRev.S,2),1);
        modelRev.ub= inf*ones(size(modelRev.S,2),1);
    case 'reconstruction'
        %use reconstruction reactions
        modelRev.lb=model.lb(rxnBool2);
        modelRev.ub=model.ub(rxnBool2);
end
modelRev.mets=model.mets(metBool2);
modelRev.rxns=model.rxns(rxnBool2);

[tStep, rssStep] = localStepStart();
fluxConsistencySupplied = isfield(model,'fluxConsistentMetBool') && isfield(model,'fluxConsistentRxnBool');
if ~isfield(model,'fluxConsistentMetBool') || ~isfield(model,'fluxConsistentRxnBool')
    param.epsilon=getCobraSolverParams('LP', 'feasTol')*10;
    param.modeFlag=0;
    param.method='fastcc';
    %[fluxConsistentMetBool, fluxConsistentRxnBool, fluxInConsistentMetBool, fluxInConsistentRxnBool, model, fluxConsistModel] = findFluxConsistentSubset(model, param, printLevel)
    [fluxConsistentMetBoolTmp,fluxConsistentRxnBoolTmp,fluxInConsistentMetBoolTmp,fluxInConsistentRxnBoolTmp,~,~] = findFluxConsistentSubset(modelRev,param,printLevel-1);
    %build the vector the same size as the original S
    model.fluxConsistentMetBool=false(nMet,1);
    model.fluxConsistentMetBool(metBool2,:)=fluxConsistentMetBoolTmp;
    
    model.fluxConsistentRxnBool=false(nRxn,1);
    model.fluxConsistentRxnBool(rxnBool2,:)=fluxConsistentRxnBoolTmp;
end
if fluxConsistencySupplied
    stepTiming = localStepEnd(stepTiming, 'findFluxConsistentSubset (skipped)', tStep, rssStep, true);
else
    stepTiming = localStepEnd(stepTiming, 'findFluxConsistentSubset', tStep, rssStep);
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%eliminate the metabolites and reactions that are stoichiometrically
%inconsistent or flux inconsistent from further consideration, but keep the
%flux consistent exchange reactions, also eliminate scalar multiples
rxnBool3=(model.SConsistentRxnBool | ~model.SIntRxnBool)  & model.FRuniqueColBool & model.fluxConsistentRxnBool;
if 0
    metBool3 = model.SConsistentMetBool & model.fluxConsistentMetBool & model.FRuniqueRowBool & model.FRnonZeroRowBool1;
else
    notMetBool3 = getCorrespondingRows(model.S,true(size(model.S,1),1),~rxnBool3,'exclusive');
    metBool3 = ~notMetBool3;
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%thermodynamic flux consistency
paramThermoFluxConsistency.formulation = 'pqzw';
paramThermoFluxConsistency.epsilon = getCobraSolverParams('LP', 'feasTol')*10;
paramThermoFluxConsistency.printLevel = 1;
paramThermoFluxConsistency.nMax = 40;
paramThermoFluxConsistency.relaxBounds=0;
paramThermoFluxConsistency.debug =1;
paramThermoFluxConsistency.secondaryRemoval=0;%dont remove additional metabolites and reactions

if 0
    save('pre_findThermoConsistentFluxSubset_model','model','paramThermoFluxConsistency','metBool3', 'rxnBool3')
    return
end

% [thermoFluxConsistentMetBool,thermoFluxConsistentRxnBool,model,thermoConsistModel] = findThermoConsistentFluxSubset(model, param, removeMetBool, removeRxnBool)
[tStep, rssStep] = localStepStart();
[~,~,~,thermoConsistModel] = findThermoConsistentFluxSubset(model, paramThermoFluxConsistency, ~metBool3, ~rxnBool3);
stepTiming = localStepEnd(stepTiming, 'findThermoConsistentFluxSubset', tStep, rssStep);

% findThermoConsistentFluxSubset may remove other metabolites and reactions
boolMet = ismember(model.mets,thermoConsistModel.mets);
boolRxn = ismember(model.rxns,thermoConsistModel.rxns);

%build the vectors the same size as the original S
model.thermoFluxConsistentMetBool=false(nMet,1);
model.thermoFluxConsistentMetBool(boolMet,:)=thermoConsistModel.thermoFluxConsistentMetBool;
%bidirectional
model.thermoFluxConsistentRxnBool=false(nRxn,1);
model.thermoFluxConsistentRxnBool(boolRxn,:)=thermoConsistModel.thermoFluxConsistentRxnBool;
%forward
model.thermoFwdFluxConsistentRxnBool=false(nRxn,1);
model.thermoFwdFluxConsistentRxnBool(boolRxn,:)=thermoConsistModel.thermoFwdFluxConsistentRxnBool;
%reverse
model.thermoRevFluxConsistentRxnBool=false(nRxn,1);
model.thermoRevFluxConsistentRxnBool(boolRxn,:)=thermoConsistModel.thermoRevFluxConsistentRxnBool;
clear model2

% Unable to perform assignment because the size of the left side is 5548-by-1 and the size of the right side is 8438-by-1.
% 
% Error in checkModelProperties (line 378)
% model.fluxConsistentMetBool(metBool3,:)=model2.fluxConsistentMetBool;
% 
% Error in driver_humanModelComparison (line 93)
%         model = checkModelProperties(model,printLevel);


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%eliminate the metabolites and reactions that are stoichiometrically
%inconsistent or flux inconsistent or thermodynamically inconsistent from further consideration, but keep the
%flux consistent exchange reactions, also eliminate scalar multiples
metBool4= model.SConsistentMetBool & model.thermoFluxConsistentMetBool & model.fluxConsistentMetBool & model.FRuniqueRowBool & model.FRnonZeroRowBool1;
rxnBool4=(model.SConsistentRxnBool | ~model.SIntRxnBool)  & model.FRuniqueColBool & model.fluxConsistentRxnBool & model.thermoFluxConsistentRxnBool;

%find rows that are not all zero when a subset of reactions omitted
A3=[F(:,rxnBool4) R(:,rxnBool4)];
model.FRnonZeroRowBool = any(A3,2);

%find cols that are not all zero when a subset of metabolites omitted
A3=[F(metBool4,:); R(metBool4,:)];
model.FRnonZeroColBool = any(A3,1)';

%only report for the latest subset of rows
if any(~model.FRnonZeroRowBool & metBool4) && printLevel>0
    fprintf('%u%s\n',nnz(~model.FRnonZeroRowBool & metBool4),' zero rows of [F,R]')
    for i=1:nMet
        if ~model.FRnonZeroRowBool(i) && metBool4(i)
            fprintf('%s%s\n',model.mets{i},': is a zero row of [F,R]')
        end
    end
    fprintf('\n')
end

%only report for the latest subset of cols
if any(~model.FRnonZeroColBool & rxnBool4) && 0
    fprintf('%u%s\n',nnz(~model.FRnonZeroColBool & rxnBool4),' zero cols of consistent [F;R]')
    for i=1:nRxn
        if ~model.FRnonZeroColBool(i) && rxnBool4(i)
            fprintf('%s%s\n',model.rxns{i},': is a zero col of consistent [F;R]')
        end
    end
    fprintf('\n')
end

%pause(eps)

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% A4=F(:,rxnBool3)+R(:,rxnBool3);%invariant to direction of reaction
%
% %detect the cols of A that are identical upto scalar multiplication
% %divide each col by the sum of each row.
% sumA4             = sum(A4,1);
% sumA4(sumA4==0)   = 1;
% normalA4          = A4*diag(1./sumA4);
%
% %get unique cols, but do not change the order
% % [C,IA,IC] = unique(A,'rows') also returns index vectors IA and IC such
% % that C = A(IA,:) and A = C(IC,:).
% [uniqueColsA,IA,IC] = unique(normalA4','rows','stable');
% model.FRuniqueColBool2=zeros(nRxn,1);
% model.FRuniqueColBool2(IA)=1;
%
% if any(~model.FRuniqueColBool2 & rxnBool3)
%     fprintf('%u%s\n',nnz(~model.FRuniqueColBool2 & rxnBool3),' non-unique cols of consistent [F;R]')
%     for i=1:nRxn
%         if ~model.FRuniqueColBool(i) && rxnBool1(i)
%             fprintf('%s%s\n',model.rxns{i},': not unique col of consistent [F;R]')
%         end
%     end
% end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% The largest connected component - not necessary, flux consistency takes
% care of this

% if 1
%     %connected rows of [F,R] and columns of [F;R]
%     [model.connectedRowsFRBool,model.connectedColsFRVBool]=connectedFR(F,R);
%     [~,maxInd]=max(sum(model.connectedRowsFRBool,1));
%     model.largestConnectedRowsFRBool=model.connectedRowsFRBool(:,maxInd);
%     [~,maxInd]=max(sum(model.connectedColsFRVBool,1));
%     model.largestConnectedColsFRVBool=model.connectedColsFRVBool(:,maxInd);
% else
%     %largest connected rows of [F,R] and columns of [F;R]
%     [model.largestConnectedRowsFRBool,model.largestConnectedColsFRVBool]=largestConnectedFR(F,R);
% end

% bypass test for connectedness
model.largestConnectedRowsFRBool=true(nMet,1);
model.largestConnectedColsFRVBool=true(nRxn,1);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% diagnostics
if printLevel>0
    fprintf('\n%s\n','Diagnostics on size of boolean vectors for rows:')
    fprintf('%s%u\n','SConsistentMetBool:         ',nnz(model.SConsistentMetBool))
    fprintf('%s%u\n','fluxConsistentMetBool:      ',nnz(model.fluxConsistentMetBool))
    fprintf('%s%u\n','thermoFluxConsistentMetBool:      ',nnz(model.thermoFluxConsistentMetBool))
    fprintf('%s%u\n','FRuniqueRowBool:               ',nnz(model.FRuniqueRowBool))
    fprintf('%s%u\n','FRnonZeroRowBool1:              ',nnz(model.FRnonZeroRowBool1))
    fprintf('%s%u\n','FRnonZeroRowBool:              ',nnz(model.FRnonZeroRowBool))
    % fprintf('%s%u\n','largestConnectedRowsFRBool: ',nnz(model.largestConnectedRowsFRBool))

    fprintf('\n%s\n','Diagnostics on size of boolean vectors for cols:')
    fprintf('%s%u\n','SIntRxnBool:                 ',nnz(model.SIntRxnBool))
    fprintf('%s%u\n','SConsistentRxnBool:          ',nnz(model.SConsistentRxnBool))
    fprintf('%s%u\n','fluxConsistentRxnBool:       ',nnz(model.fluxConsistentRxnBool))
    fprintf('%s%u\n','thermoFluxConsistentRxnBool:       ',nnz(model.thermoFluxConsistentRxnBool))
    fprintf('%s%u\n','FRuniqueColBool:               ',nnz(model.FRuniqueColBool))
    fprintf('%s%u\n','FRnonZeroColBool1:              ',nnz(model.FRnonZeroColBool1))
    fprintf('%s%u\n','FRnonZeroColBool:              ',nnz(model.FRnonZeroColBool))
    %fprintf('%s%u\n','largestConnectedColsFRVBool: ',nnz(model.largestConnectedColsFRVBool))
    fprintf('\n')
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%only use rows that are nonzero, unique upto positive scaling, part of
%the maximal conservation vector, and part of the largest component
selection='e';
switch selection
    case 'a'
        model.FRrows = model.SConsistentMetBool...
            & model.fluxConsistentMetBool...
            & model.FRnonZeroRowBool...
            & model.FRuniqueRowBool;
        model.FRVcols = (model.SConsistentRxnBool | ~model.SIntRxnBool)...
            & model.fluxConsistentRxnBool...
            & model.FRuniqueColBool...
            & model.FRnonZeroColBool;
    case 'b'
        %exchange reactions not considered when rank([F,R]) measured
        model.FRrows = model.SConsistentMetBool...
            & model.fluxConsistentMetBool...
            & model.FRnonZeroRowBool...
            & model.FRuniqueRowBool;
        model.FRVcols = model.SConsistentRxnBool...
            & model.fluxConsistentRxnBool...
            & model.FRuniqueColBool...
            & model.FRnonZeroColBool;
    case 'c'
        model.FRrows = model.SConsistentMetBool...
            & model.fluxConsistentMetBool...
            & model.FRnonZeroRowBool1...
            & model.FRnonZeroRowBool...
            & model.FRuniqueRowBool;
        model.FRVcols = (model.SConsistentRxnBool | ~model.SIntRxnBool)...
            & model.fluxConsistentRxnBool...
            & model.FRuniqueColBool...
            & model.FRnonZeroColBool;
    case 'd'
        model.FRrows = model.SConsistentMetBool...
            & model.fluxConsistentMetBool...
            & model.FRnonZeroRowBool1...
            & model.FRnonZeroRowBool...
            & model.FRuniqueRowBool;
        model.FRVcols = (model.SConsistentRxnBool | ~model.SIntRxnBool)...
            & model.fluxConsistentRxnBool;
    case 'e'
        model.FRrows = model.SConsistentMetBool...
            & model.fluxConsistentMetBool...
            & model.thermoFluxConsistentMetBool...
            & model.FRnonZeroRowBool1...
            & model.FRnonZeroRowBool...
            & model.FRuniqueRowBool;
        model.FRVcols = (model.SConsistentRxnBool | ~model.SIntRxnBool)...
            & model.fluxConsistentRxnBool...
            & model.thermoFluxConsistentRxnBool...
            & model.FRuniqueColBool...
            & model.FRnonZeroColBool;
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%omit both the rows and the columns as specified above
Fr = F(model.FRrows,model.FRVcols);
Rr = R(model.FRrows,model.FRVcols);
Fc = F(model.FRrows,model.FRVcols);
Rc = R(model.FRrows,model.FRVcols);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% [A,B,C]=bilinearDecomposition(model.S(model.FRrows,model.FRVcols));
% %forward and reverse half stoichiometric matrices
% Fb        =   -B;
% Fb(Fb<0)  =    0;
% Rb        =    B;
% Rb(Rb<0)  =    0;
% Fb(Fb~=0) =    1;
% Rb(Rb~=0) =    1;
% adj = inc2adj([Fb Rb]);
%
% % Test whether a graph is bipartite, if yes, return the two vertex sets
% % Inputs: graph in the form of adjancency list (neighbor list, see adj2adjL.m)
% % Outputs: True/False (boolean), empty set (if False) or two sets of vertices
% tic
% [isit,partA,partB]=isbipartite(adj2adjL(adj));
% toc
% %pause(eps)

if 0
    % check rank of bilinear version
    [A,B,C]=bilinearDecomposition(Fr-Rr);
    %forward and reverse half stoichiometric matrices
    Frb        =   -B;
    Frb(Frb<0)  =    0;
    Rrb        =    B;
    Rrb(Rrb<0)  =    0;
    
    %rank of [F R]
    [rankBilinearFrRr,bilinearFrRrp,bilinearFrRrq] = getRankLUSOL([Frb Rrb]);
    model.Frb=Frb;
    model.Rrb=Rrb;
    model.rankBilinearFrRr=rankBilinearFrRr;
    %pause(eps)
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%rank of [F R]
[tStep, rssStep] = localStepStart();
[rankFR,FRp,FRq]      = getRankLUSOL([Fr Rr]);
stepTiming = localStepEnd(stepTiming, 'rankFR', tStep, rssStep);

%indices of rows that are dependent
ind=find(model.FRrows);
iR=ind(FRp(1:rankFR));
dR=ind(FRp(rankFR+1:length(FRp)));
model.FRdrows=false(nMet,1);
model.FRdrows(dR)=1;
model.FRirows=false(nMet,1);
model.FRirows(iR)=1;
model.FRq=FRq;
model.FRp=FRp;
model.Fr=Fr;
model.Rr=Rr;

model.rankFR=rankFR;                    %rank of [F R], when using only FRrows

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%rank of [F;R]
[tStep, rssStep] = localStepStart();
[rankFRV,FRVp,FRVq]  = getRankLUSOL([Fc;Rc]);
stepTiming = localStepEnd(stepTiming, 'rankFRV', tStep, rssStep);

%boolean of non-exchange columns that are dependent
vertInd=find(model.FRVcols);
iC=vertInd(FRVq(1:rankFRV));
dC=vertInd(FRVq(rankFRV+1:length(FRVq)));
model.rankFRV=rankFRV;                  %rank of [F;R], when using only FRVcols
model.FRVdcols=false(nRxn,1);
model.FRVdcols(dC)=1;
model.FRVicols=false(nRxn,1);
model.FRVicols(iC)=1;
model.FRVq=FRVq;
model.FRVp=FRVp;
model.Fc=Fc;
model.Rc=Rc;

%sanity check: every row (column) used for a rank is classified as independent or
%dependent, none as both, and no other row (column) is classified
if any(xor(model.FRirows | model.FRdrows, model.FRrows)) || any(model.FRirows & model.FRdrows)
    error('checkModelProperties:rowClassification', ...
        'The rows of [F R] used for the rank are not partitioned into independent and dependent rows.')
end
if any(xor(model.FRVicols | model.FRVdcols, model.FRVcols)) || any(model.FRVicols & model.FRVdcols)
    error('checkModelProperties:colClassification', ...
        'The columns of [F;R] used for the rank are not partitioned into independent and dependent columns.')
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%examine the dependencies between rows and columns if any
model.FRrowRankDeficiency=nnz(model.FRrows)-rankFR;
if model.FRrowRankDeficiency>0
    T  = [Fr Rr];
    %code from Michael
    C1 = T(FRp(1:rankFR),:);
    C2 = T(FRp(rankFR+1:length(FRp)),:);
    W0 = C1' \ C2'; % solves LS problems min ||C1'*W_k - C2_k'||

    model.FRW=sparse(model.FRrowRankDeficiency,nMet);
    model.FRW(:,iR)=W0';%L
    model.FRW(:,dR)=-speye(model.FRrowRankDeficiency);

    % indices of independent rows that other rows are dependent on
    wR=find(sum(abs(model.FRW),1)>0)';
    model.FRwrows=false(nMet,1);
    model.FRwrows(wR)=1;

    % sanity checks
    disp(norm(C1'*W0 - C2',inf)) %should be zero
    disp(norm([W0',-speye(model.FRrowRankDeficiency)]*[C1;C2],inf)) %should be zero

    W = sparse(model.FRrowRankDeficiency,size([Fr Rr],1));
    W(:,FRp(1:rankFR))=W0';
    W(:,FRp(rankFR+1:length(FRp)))=-speye(model.FRrowRankDeficiency);
    disp(norm(W*[Fr Rr],inf)) %should be zero

    model.FRW=sparse(model.FRrowRankDeficiency,nMet);
    model.FRW(:,model.FRrows)=W;
    disp(norm(model.FRW*[F(:,model.FRVcols), R(:,model.FRVcols)],inf)) %should be zero
    %%%%% N B %%%%
    disp(norm(model.FRW*[F,R],inf)) % will not in general be zero as other columns of [F R] could contribute

    % nnz(W)
    % figure; spy(W)
    % figure; spy(abs(W) > 1e-3)  % say

end

model.FRcolRankDeficiency=nnz(model.FRVcols)-rankFRV;
if model.FRcolRankDeficiency>0
    VT  = [Fc;Rc];
    %code from Michael
    VC1  = VT(:,model.FRVq(1:rankFRV)); % independent columns
    VC2  = VT(:,model.FRVq(rankFRV+1:size(VT,2))); % dependent columns
    VW0  = VC1 \ VC2; % solves LS problems min ||VC1*WV_k - VC2_k||

    model.FRVW=sparse(nRxn,model.FRcolRankDeficiency);
    model.FRVW(iC,:)=VW0; % independent columns
    model.FRVW(dC,:)=-speye(model.FRcolRankDeficiency); % dependent columns

    %indices of independent cols that other cols are dependent on
    wC=find(sum(abs(model.FRVW),2)>0);
    model.FRVwcols=false(nRxn,1);
    model.FRVwcols(wC)=1;

    if printLevel>2
        %sanity check
        disp(norm([F(model.FRrows,:); R(model.FRrows,:)]*model.FRVW,inf))%should be zero
        %%%%% N B %%%%
        disp(norm([F;R]*model.FRVW,inf)) % will not in general be zero as other rows [F;R] could contribute
    end

    % nnz(VW0)
    % figure; spy(VW0)
    % figure; spy(abs(VW0) > 1e-3)  % say
end


%%Numerical properties of a stoichiometric matrix
%rank of S
[tStep, rssStep] = localStepStart();
[rankS,p,q]= getRankLUSOL(model.S);
model.rankS=rankS;
stepTiming = localStepEnd(stepTiming, 'rankS', tStep, rssStep);

k=1;
%maximum and minimum nonzero magnitude stoichiometric coefficient (both 0 if S has no nonzero)
absSij = abs(nonzeros(model.S));
if isempty(absSij)
    absSij = 0;
end
model.maxSij=full(max(absSij));
model.minSij=full(min(absSij));
model.checkModelPropertiesTiming = stepTiming;
end

function [tStep, rssBefore] = localStepStart()
% variationalKinetics feature 090: start a timed step.
tStep = tic;
rssBefore = localVmRSS();
end

function stepTiming = localStepEnd(stepTiming, name, tStep, rssBefore, skipped)
% variationalKinetics feature 090: close a timed step; a skipped step records 0 seconds.
if ~exist('skipped','var') || isempty(skipped)
    skipped = false;
end
seconds = toc(tStep);
if skipped
    seconds = 0;
end
stepTiming(end+1) = struct('step', name, 'seconds', seconds, ...
    'rssBeforeBytes', rssBefore, 'rssAfterBytes', localVmRSS());
end

function bytes = localVmRSS()
% Resident memory of this process from /proc/self/status, in bytes; NaN where unavailable.
% Read inline so that this COBRA function depends on no caller's code.
bytes = NaN;
fid = fopen('/proc/self/status', 'r');
if fid < 0
    return
end
closer = onCleanup(@() fclose(fid));
line = fgetl(fid);
while ischar(line)
    if strncmp(line, 'VmRSS:', 6)
        value = sscanf(line(7:end), '%f');
        if ~isempty(value)
            bytes = value(1) * 1024;
        end
        return
    end
    line = fgetl(fid);
end
end
