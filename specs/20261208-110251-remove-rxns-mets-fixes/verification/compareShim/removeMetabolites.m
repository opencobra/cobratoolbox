function varargout = removeMetabolites(varargin)
% Comparison shim (feature 20261208-110251-remove-rxns-mets-fixes, T017); see removeRxns.m in this
% folder and compareRemoveCall.
[out, nOut] = compareRemoveCall('removeMetabolites', varargin, 2, nargout);
varargout = out(1:max(nargout, 1));
if nOut < max(nargout, 1)
    error('removeMetabolites has %d outputs', nOut);
end
end
