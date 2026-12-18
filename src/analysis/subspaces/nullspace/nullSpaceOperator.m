function nullS = nullSpaceOperator(S, scale, printLevel, lusolOptions)
% Uses LUSOL to compute a nullspace operator `nullS`
% We assume `S` is `m x n` with :math:`m < n` with rank `r`.
% First `nullS = nullSpaceOperator(S)`
% computes a structure `nullS` from an `m x n` sparse matrix `S` (:math:`m < n`).
% Second, if `V` is an `(n-r) x k` sparse matrix :math:`(k \geq 1)`,
% `W = nullSpaceOperatorApply(nullS, V)`;
% computes an `n x k` sparse matrix `W` from `V` such that :math:`S W = 0`.
%
% This is an operator form of finding an `n x (n-r)` matrix `Z`
% such that :math:`S Z = 0` and then computing :math:`W = Z V`.
% The aim is to obtain `W` without forming `Z` explicitly.
%
% `nullS.rank` returns the rank of `S` :math:`(r \leq m)`.
% It doesn't matter if :math:`rank < m`.
%
% USAGE:
%
%    nullS = nullSpaceOperator(S, scale, printLevel, lusolOptions)
%
% INPUTS:
%    S:             `m x n` matrix
%
% OPTIONAL INPUTS:
%    scale:         {(1), 0} geometric mean scaling of `S`
%    printLevel:    {(1), 0}
%    lusolOptions:  structure of `lusol_obj.luset()` options (glnxa64, maci64); each
%                   field given overrides the default, e.g. `nzinit`, `pivot`, `Ltol1`.
%                   Default: LUSOL defaults (threshold partial pivoting, Ltol1 10)
%                   with initial storage `nzinit = min(5e8, max(1e5, 5*nnz(S)))`.
%
% OUTPUT:
%    nullS:         nullspace operator to be used with `nullSpaceOperatorApply.m`
%
%                     * nullS.rank - rank of `S`
%
% NOTE:
%
%    Requires Nick Henderson's 64 bit LUSOL interface to be intalled and added
%    to the matlab path. See https://github.com/nwh/lusol
%    see also https://web.stanford.edu/group/SOL/software/lusol/
%
%    Initial storage, December 2026 (feature 20261217-190153-lusol-nullspace-accuracy):
%    with LUSOL's default `nzinit = 0`, the factorisation of a 78,381 x 57,983 matrix
%    (the transposed stoichiometric matrix of a whole-body model) returned the expected
%    rank but one column of the nullspace basis with relative residual 0.1, and no
%    error. With `nzinit` of 5*nnz(S) or more the basis was exact. The default is now
%    `nzinit = min(5e8, max(1e5, 5*nnz(S)))`; the rank and the basis are unchanged
%    on matrices that were already factorised accurately. `getNullSpace` checks the
%    residual of the basis and retries with other options if needed.
%
%    Unscaled option, December 2026 (same feature): `scale = 0` always raised
%    "Unrecognized function or variable 'A'", because the matrix factorised (`A`) and
%    the column scaling (`Cinv`) were defined only when scaling. With `scale = 0` the
%    unscaled `S` is now factorised and `nullS.Cinv` is the identity. The 32-bit branch
%    now returns its rank in `nullS.rank` (it was computed but not returned).
%
% .. Authors:
%       - Michael Saunders 02 May 2008: First version of nullspaceLUSOLform.m.
%       load iCore_stoich_mu_Stanford.mat   % loads a matrix A;
%       nullS = nullspaceLUSOLform(A);      % forms Z.
%       - Ronan Fleming 20 Jan 2015: Updated to use Nick Henderson's 64 bit LUSOL interface
%       and renamed nullSpaceOperator
%       - Ronan Fleming Dec 2026: LUSOL initial storage rule and optional lusolOptions

if ~exist('scale','var') || isempty(scale) %by default turn on scaling
    scale=1;
end
if ~exist('printLevel','var') || isempty(printLevel)
    printLevel=1;
end
if ~exist('lusolOptions','var') || isempty(lusolOptions)
    lusolOptions = struct();
end

[m,n] = size(S);
if printLevel
    fprintf('\nsize(S) = %10g x %10g', m,n);
end

% if m >= n
%   fprintf('\nS must have fewer rows than columns\n')
%   return
% end

if ~issparse(S)
    if printLevel
        disp('Converting dense S to sparse(S)')
    end
    S = sparse(S);
end

if printLevel
    fprintf('\n nnz(S) = %10g\n\n', nnz(S))
end

if scale
    %%%%%%% Scale S
    tic
    scltol  = 0.9;
    [cscale,rscale] = gmscale(S,sign(printLevel),scltol);

    Cinv = spdiags(1./cscale,0,n,n);
    Rinv = spdiags(1./rscale,0,m,m);
    A = Rinv*S*Cinv;

    if printLevel
        toc
    end

    %%%%%%% Factorize A = the scaled S
else
    %%%%%%% Factorize A = S, unscaled
    A = S;
    Cinv = speye(n);
end
tic

archstr = computer('arch');
archstr = lower(archstr);
switch archstr
    case {'win32', 'win64'}
         error('%s\n','nullSpaceOperator sampler not compatible with windows OS.')
    case {'glnxa86'}
        % REQUIRED: lusolSet.m and lusolFactor.m (which calls the LUSOL mex-file).
        % 02 May 2008: (MAS) First version of nullspaceLUSOLform.m.
        options = lusolSet();
        options.Pivoting  = 'TRP';
        options.FactorTol = 1.5;
        options.nzinit = 1e7;

        [L,U,p,q,options] = lusolFactor(A',options);   % Note A'
        r = options.Rank;
        L     = L(p,p);      % New L is strictly lower triangular (and square).
        % U     = U(p,q);      % New U would be upper trapezoidal the size of S'.

    case {'glnxa64','maci64'}
        if ~isempty(which('lusol_obj'))
            % generate default options
            options = lusol_obj.luset();
            % |--------+----------+----------------------------------------------------|
            % | param  |  default | description                                        |
            % |--------+----------+----------------------------------------------------|
            %
            % lusol_obj options
            % |--------+----------+----------------------------------------------------|
            % | nzinit |        0 | minimum length for storage arrays                  |
            % |--------+----------+----------------------------------------------------|
            %
            % LUSOL integer parameters
            % |--------+----------+----------------------------------------------------|
            % | maxcol |        5 | max num cols searched for piv element              |
            % | pivot  |    'TPP' | pivoting method {'TPP','TRP','TCP','TSP'}          |
            % | keepLU |        1 | keep the nonzeros, if 0, permutations are computed |
            % |--------+----------+----------------------------------------------------|
            %
            % LUSOL real parameters
            % |--------+----------+----------------------------------------------------|
            % | Ltol1  |     10.0 | max Lij allowed, default depends on pivot method   |
            % | Ltol2  |     10.0 | max Lij allowed during updates                     |
            % | small  |  eps^0.8 | absolute tolerance for treating reals as zero      |
            % | Utol1  | eps^0.67 | absolute tol for flagging small diags of U         |
            % | Utol2  | eps^0.67 | rel tol for flagging small diags of U              |
            % | Uspace |      3.0 |                                                    |
            % | dens1  |      0.3 |                                                    |
            % | dens2  |      0.5 |                                                    |
            % |--------+----------+----------------------------------------------------|

            % initial storage: with nzinit = 0, LUSOL can return a wrong nullspace
            % column without an error on large matrices (see NOTE in the header)
            options.nzinit = min(5e8, max(1e5, 5*nnz(A)));
            % caller's options override the defaults (e.g. pivot 'TRP', Ltol1 1.5)
            optionNames = fieldnames(lusolOptions);
            for k = 1:numel(optionNames)
                options.(optionNames{k}) = lusolOptions.(optionNames{k});
            end

            %factorise
            mylu = lusol_obj(A', options);

            %extract results
            stats = mylu.stats();
            options.Inform = stats.inform;
            options.Nsing  = stats.nsing;
            options.Growth = stats.growth;

            %matrices
            L = mylu.L0();
            U = mylu.U();
            % row permutation
            p = mylu.p();
            % column permutation
            q = mylu.q();

            L     = L(p,p);      % New L is strictly lower triangular (and square).
            % U     = U(p,q);      % New U would be upper trapezoidal the size of S'.

            %return the rank of the matrix
            r=mylu.rank();

            %    lu.factorize inform codes:
            switch stats.inform
                case 0
                    if printLevel>0
                        fprintf('%s\n','The LU factors were obtained successfully.')
                    end
                case 1
                    if printLevel>0
                        fprintf('%s\n','U appears to be singular, as judged by lu6chk.');
                    end
                case 3
                    fprintf('%s\n','Some index pair indc(l), indr(l) lies outside the matrix dimensions 1:m , 1:n.');
                case    4
                    fprintf('%s\n','Some index pair indc(l), indr(l) duplicates another such pair.');
                case    7
                    fprintf('%s\n','The arrays a, indc, indr were not large enough.');
                    fprintf('%s\n','Their length "lena" should be increase to at least');
                    fprintf('%s\n','The value "minlen" given in luparm(13).');
                case 8
                    fprintf('%s\n','There was some other fatal error.  (Shouldn''t happen!)');
                case 9
                    fprintf('%s\n','No diagonal pivot could be found with TSP or TDP.');
                    fprintf('%s\n','The matrix must not be sufficiently definite or quasi-definite.');
            end

            if stats.inform~=0 && stats.inform~=1
                % solve Ax=b
                b = ones(size(A',1),1);
                x = mylu.solve(b);
                % multiply Ax
                b2 = mylu.mulA(x);
                % check the result
                fprintf('%s\t%g\n','Check norm(b-b2) : ', norm(b-b2))
            end
        else
            error('%s\n','nullspaceLUSOLform Cannot find lusol_obj.m from lusol interface. Make sure https://github.com/nwh/lusol is intalled and added to the matlab path.')
        end
end


if printLevel
    toc
end

% P*S'(:,q) = L*U means inv(L)*P*S'*Q = U, where Q is the perm from q
% and the bottom rows of U are zero: U(rank+1:n,:) = 0.
% This means (Q'*S*P')*inv(L') = U'   has its last columns = 0.
% Hence,         S*(P'*inv(L') = Q*U' has its last columns = 0.
% Q has no effect.
% Hence the null space of S is Z = the last cols of P'*inv(L'):
% When S is scaled as S = R*A*C, we have Z = Cinv*P'*inv(L')[0;I].

nullS.Cinv = Cinv;
nullS.L    = L;
nullS.p    = p;
nullS.q    = q;
nullS.rank = r;

if printLevel
    fprintf('\nnRows(S) = %10g', m)
    fprintf('\nnCols(S) = %10g', n)
    fprintf('\nrank(S) = %10g', r)
    fprintf('\nnnz(L)  = %10g', nnz(L))
    fprintf('\nnnz(U)  = %10g', nnz(U))
    fprintf('\nnull(S) is represented by L, permutation p, and column scaling Cinv\n\n')
end
return
end
