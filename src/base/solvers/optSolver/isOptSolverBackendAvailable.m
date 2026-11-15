function [available, reason] = isOptSolverBackendAvailable(backend)
% Reports whether an optSolver backend can be used through the `optsolver_solve` MEX gateway.
%
% USAGE:
%
%    [available, reason] = isOptSolverBackendAvailable(backend)
%
% INPUT:
%    backend:     'gurobi' or 'mosek'
%
% OUTPUTS:
%    available:   true when `optsolver_solve` is on the path as a MEX file, answers its capabilities query,
%                 was built with this backend, and reports the backend available (library loaded, licence
%                 accepted)
%    reason:      '' when available; otherwise why not
%
% NOTE:
%    `optsolver_solve` is built only for RunMat (`src/base/solvers/optSolver/buildOptSolverMex.sh`) into a folder
%    that only the RunMat start-up adds to the path, so in MATLAB the backends are reported unavailable and the
%    vendor interfaces (`gurobi`, `mosek`) are used. This is a capability check, not a runtime test.
%    Contract: specs/20261115-173718-runmat-testall-optsolver/contracts/optsolver-mex.md
%
% .. Author: - Feature 20261115-173718-runmat-testall-optsolver.

available = false;
reason = '';
if exist('optsolver_solve', 'file') ~= 3
    reason = ['optsolver_solve MEX file not on the path (it is built only for RunMat; see ' ...
        'src/base/solvers/optSolver/buildOptSolverMex.sh)'];
    return
end
try
    caps = optsolver_solve('capabilities');
catch ME
    % a MEX file found but not loadable here, e.g. a RunMat build on MATLAB's path
    where = 'no stack';
    if ~isempty(ME.stack)
        where = sprintf('%s:%d', ME.stack(1).file, ME.stack(1).line);
    end
    reason = sprintf('optsolver_solve could not be loaded or queried: %s (%s) [%s]', ME.message, ...
        ME.identifier, where);
    return
end
if ~isstruct(caps) || ~isfield(caps, backend)
    reason = sprintf('optsolver_solve was built without the %s backend', backend);
    return
end
backendCaps = caps.(backend);
available = isfield(backendCaps, 'available') && logical(backendCaps.available);
if ~available
    if isfield(backendCaps, 'reason') && ~isempty(backendCaps.reason)
        reason = sprintf('%s backend unavailable: %s', backend, char(backendCaps.reason));
    else
        reason = sprintf('%s backend unavailable', backend);
    end
end
end
