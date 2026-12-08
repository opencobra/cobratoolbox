function varargout = removeRxns(varargin)
% Comparison shim (feature 20261208-110251-remove-rxns-mets-fixes, T017). Placed first on the
% path by runCompareSuite, it runs the base commit's removeRxns (removeRxns_base) and the fixed one
% (removeRxns_new) on the same inputs, records one JSON line comparing their outputs, and returns
% the fixed outputs. See compareRemoveCall.
[out, nOut] = compareRemoveCall('removeRxns', varargin, 3, nargout);
varargout = out(1:max(nargout, 1));
if nOut < max(nargout, 1)
    error('removeRxns has %d outputs', nOut);
end
end
