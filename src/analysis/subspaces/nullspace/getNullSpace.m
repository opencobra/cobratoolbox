function [Z, rankS, residual] = getNullSpace(S, printLevel, param)
% Calculates the nullspace of `S` for `full(S)` or :math:`rank(S) == m`.
% If full row rank i.e. `rank(S) = m`, it's much faster to work with a sparse LU.
%
% USAGE:
%
%    [Z, rankS, residual] = getNullSpace(S, printLevel, param)
%
% INPUT:
%    S:             `m x n` stoichiometric matrix
%
% OPTIONAL INPUTS:
%    printLevel:    {0, (1)}, 0 means quiet
%    param:         structure with optional fields
%
%                     * .tol - relative residual above which the basis is computed again
%                       with other LUSOL options and, if still above, reported (default 1e-9)
%                     * .onInaccurate - {('warning'), 'error'}: what to do when no attempt
%                       reaches `tol`: return the basis with the smallest residual and raise
%                       the warning `getNullSpace:inaccurate`, or raise the error
%                       `getNullSpace:inaccurate`
%                     * .nzinit - LUSOL initial storage for the first attempt (default
%                       `min(5e8, max(1e5, 5*nnz(S)))`, see `nullSpaceOperator`)
%
% OUTPUTS:
%    Z:             (right) null space of `S` , S*Z = 0 (when :math:`m \leq n`, otherwise [])
%    rankS:         scalar giving rank of `S`
%    residual:      relative residual of `Z`, the maximum over its columns `z` of
%                   `max(abs(S*z)) / max(abs(z))`; 0 when `Z` is empty
%
% NOTE:
%
%    On glnxa64 and maci64 the basis comes from a LUSOL factorisation
%    (`nullSpaceOperator`). If its residual exceeds `param.tol`, the factorisation is
%    repeated with ten times the initial storage, then with threshold rook pivoting
%    (`pivot` 'TRP', `Ltol1` 1.5); the first attempt within `tol` is returned. On other
%    platforms the residual is computed and reported the same way, without retries.
%
%    Accuracy check, December 2026 (feature 20261217-190153-lusol-nullspace-accuracy):
%    before, `norm(S*Z, inf)` was only printed (printLevel > 0) and an inaccurate basis
%    was returned silently; on a 78,381 x 57,983 matrix one column had relative
%    residual 0.1. Outputs 1 and 2 are unchanged when the first attempt is accurate.
%
% .. Author: - 20 Jan 2015: Updated to use Nick Henderson's 64 bit LUSOL interface by Ronan Fleming
%            - Dec 2026: residual output, retries and warning or error by Ronan Fleming

if ~exist('printLevel','var') || isempty(printLevel)
    printLevel=1;
end
if ~exist('param','var') || isempty(param)
    param = struct();
end
if ~isfield(param, 'tol') || isempty(param.tol)
    param.tol = 1e-9;
end
if ~isfield(param, 'onInaccurate') || isempty(param.onInaccurate)
    param.onInaccurate = 'warning';
end
if ~ismember(param.onInaccurate, {'warning', 'error'})
    error('getNullSpace:badParam', 'param.onInaccurate must be ''warning'' or ''error'', not ''%s''.', param.onInaccurate)
end

[m,n]   = size(S);
if m>n & 0%TODO need to check this
    error('getNullSpace only tested when the number of rows of S is less than the number of columns')
end

gmscale=1;%by default, use geometric mean scaling of S
nAttempts = 1;
archstr = computer('arch');
archstr = lower(archstr);
switch archstr
    case {'win32', 'win64'}        
        if issparse(S) && any(size(S) > 3000)
            [Z,rankS] = sparseNull(S);
            
        else % for small matrices or those which are full, use the normal matlab functions
            Z = null(full(S));
            rankS = rank(full(S));
        end
        residual = nullspaceResidual(S, Z);
    case {'glnxa64','maci64','glnxa86'}
        % LUSOL options of each attempt: the storage rule of nullSpaceOperator (or
        % param.nzinit), ten times that storage, then threshold rook pivoting
        ruleStorage = min(5e8, max(1e5, 5*nnz(S)));
        if isfield(param, 'nzinit') && ~isempty(param.nzinit)
            firstStorage = param.nzinit;
        else
            firstStorage = ruleStorage;
        end
        moreStorage = min(5e8, 10*ruleStorage);
        attempts = {struct('nzinit', firstStorage), struct('nzinit', moreStorage), ...
            struct('nzinit', moreStorage, 'pivot', 'TRP', 'Ltol1', 1.5)};
        if moreStorage == firstStorage
            attempts(2) = [];
        end
        for k = 1:numel(attempts)
            nullS = nullSpaceOperator(S,gmscale,printLevel,attempts{k}); % forms a structure nullS.
            rankK = nullS.rank;
            V     = speye(n-rankK,n-rankK);       % is a sparse I of order n-rankK.
            ZK    = nullSpaceOperatorApply(nullS,V); % satisfies S*Z = 0.
            residualK = nullspaceResidual(S, ZK);
            nAttempts = k;
            if k == 1 || residualK < residual
                Z = ZK;
                rankS = rankK;
                residual = residualK;
            end
            if residual <= param.tol
                break
            end
            if printLevel > 0 && k < numel(attempts)
                fprintf('getNullSpace: relative residual %8.1e > tol %8.1e with LUSOL options %s, trying again.\n', ...
                    residualK, param.tol, optionsText(attempts{k}));
            end
        end
    otherwise 
        Z = null(full(S));
        rankS = rank(full(S));
        residual = nullspaceResidual(S, Z);
end

if residual > param.tol
    message = sprintf(['getNullSpace: the nullspace basis has relative residual max|S*z|/max|z| = %.3g, ' ...
        'above param.tol = %.3g, after %d attempt(s).'], residual, param.tol, nAttempts);
    if strcmp(param.onInaccurate, 'error')
        error('getNullSpace:inaccurate', '%s', message)
    else
        warning('getNullSpace:inaccurate', '%s Returning the basis with the smallest residual.', message)
    end
end

if printLevel
    % Check if S*Z = 0.
    SZ    = S*Z;
    normSZ= norm(SZ,inf);
    whos S Z SZ
    fprintf('norm(S*Z,inf) = %8.1e, relative residual = %8.1e\n', normSZ, residual)
end
end

function residual = nullspaceResidual(S, Z)
% Relative residual of a nullspace basis: max over the columns z of Z of
% max(abs(S*z)) / max(abs(z)); 0 when Z is empty, Inf when a column of Z is zero.
if isempty(Z)
    residual = 0;
    return
end
columnScale = full(max(abs(Z), [], 1));
columnResidual = full(max(abs(S*Z), [], 1));
ratio = columnResidual ./ columnScale;
ratio(columnScale == 0) = Inf;
residual = max(ratio);
end

function text = optionsText(options)
% One-line description of a LUSOL options structure, for progress messages.
names = fieldnames(options);
parts = cell(1, numel(names));
for k = 1:numel(names)
    value = options.(names{k});
    if ischar(value)
        parts{k} = sprintf('%s %s', names{k}, value);
    else
        parts{k} = sprintf('%s %g', names{k}, value);
    end
end
text = strjoin(parts, ', ');
end


%  20 Jan 2015: Updated to use Nick Henderson's 64 bit LUSOL interface
%  Below is old code from 32 bit version, not updated, but may be useful in future
%
% if exist('rankS','var')
%     if rankS==m
%         %If full row rank i.e. rank(S)=m, it's much faster to work with a
%         %sparse LU.
%         fprintf('%s\n','S is full row rank, using sparse LU to compute the null space');
%         AT      = sparse(S');                   % Sparse S!
%         thresh  = 0.1;                          % Improve the sparsity of LU
%         q       = colamd(AT);                   % q is a column permutation vector
%         [L,U,P] = lu(AT(:,q),thresh);           % P*AT(:,q) = L*U, with L lower trapezoidal.
%         W       = [sparse(m,n-m); speye(n-m)];  % The last n-m cols of speye(m).
%         L       = [L W];                        % makes L strictly triangular.
%
%         % P*AT(:,q) = L*U means inv(L)(P*S'*Q) = U
%         % where the bottom rows of U are zero: U(m+1:n,:) = 0.
%         % This means (Q'*S*P')*inv(L') = U'   has its last columns = 0.
%         % Hence,         S*(P'*inv(L') = Q*U' has its last columns = 0.
%         % Q has no effect.
%         % Hence the null space of S is the last cols of P'*inv(L'):
%
%         Z       = P'*((L')\W);        % satisfies S*Z = 0.
%     else
%         if issparse(S)
%             fprintf('%s\n','Attempting to convert to full matrix as this only works on full matrices');
%             S=full(S);
%         end
%
%         fprintf('%s\n','S is row rank deficient, computing the null space using QR');
%         %qr factorisation
%         [Q,R,P] = qr(S);                     % S*P = Q*R,  R trapezoidal
%
%         %if tol not provided, compute the tolerance on non-zero diagonals of R
%         if ~exist('tol')
%             %from matlab help
%             tol = max(size(S))*eps*abs(R(1,1));
%             %1e-15 is asking too much
%             if tol>1e-12
%                 tol=1e-12;
%             end
%         end
%         rankS  = length(find(abs(diag(R)) > tol));
%
%         K       = [- R(1:rankS,1:rankS) \ R(1:rankS,rankS+1:n); eye(n-rankS)];
%         Z       = P*K;
%     end
% else
%     archstr = computer('arch');
%     archstr = upper(archstr);
%     switch archstr
%         case {'GLNX86','GLNXA64'}
%             [Z,nullS,rankS] = nullspaceLUSOLtest(sparse(S),printLevel);
%
%             %Random vector in null space should should give you a small number.
%             v=Z*rand(size(Z,2),1);
%             error=norm(S*v,inf);
%             if printLevel
%                 fprintf('%s\n',['Maximum constraint violation of random vector ' num2str(error)]);
%             end
%
%         otherwise
%             if m > n
%                 Z=null(full(S));
%                 rankS=n-size(Z,2);
%             else
%                 %TODO
%                 %adapt this code to suit when m > n
%
%                 fprintf('%s\n','Attempting to convert to full matrix as this only works on full matrices');
%                 S=full(S);
%                 fprintf('%s\n','S is row rank deficient, computing the null space using QR');
%                 %qr factorisation
%                 [Q,R,P] = qr(S);                     % S*P = Q*R,  R trapezoidal
%
%                 %if tol not provided, compute the tolerance on non-zero diagonals of R
%                 if ~exist('tol')
%                     %from matlab help
%                     tol = max(size(S))*eps*abs(R(1,1));
%                     %1e-15 is asking too much
%                     if tol>1e-12
%                         tol=1e-12;
%                     end
%                 end
%                 rankS  = length(find(abs(diag(R)) > tol));
%
%                 if m <= n
%                     K       = [- R(1:rankS,1:rankS) \ R(1:rankS,rankS+1:n); eye(n-rankS)];
%                     Z       = P*K;
%                 end
%             end
%     end
% end
