function varargout = getCobraSolverParams(problemType, paramNames, paramStructure)
% This function gets the specified paramStructure in `paramNames` from
% paramStructure, the global cobra parameters variable or default values set within
% this script. 
%
% It will use values with the following priority
% paramStructure > solver type paramStructure > default paramStructure
%
% The specified paramStructure will be delt to the specified output arguements.
% See examples below.
%
% USAGE:
%
%    varargout = getCobraSolverParams(problemType, paramNames, paramStructure)
%
% INPUTS:
%    problemType:    Type of problem solved: 'LP', 'MILP', 'QP', 'MIQP', 'EP', 'CLP'
%    paramNames:    Cell array of strings containing parameter names OR one
%                   parameter name as string
%
% OPTIONAL INPUTS:
%    paramStructure:    Structure with fields pertaining to parameter values that
%                   should be used in place of global or default paramStructure.
%                   paramStructure can be set to 'default' to use the default
%                   values set within this script.
%
% OUTPUTS:
%    varargout:     Variables which each value corresponding to paramNames
%                   is output to.
%                   In addition, if paramStructure is passed as an input, then
%                   the final output argument is paramStructureOut: the given
%                   paramStructure with the fields named in paramNames set to the
%                   returned values (a new structure when paramStructure is not a
%                   structure, e.g. 'default')
%
% NOTE:
%    Without paramStructure, the values come from the global settings made
%    with `changeCobraSolverParams`, else from the defaults set within this
%    script; with paramStructure 'default', only from the defaults. (Feature
%    20261120-161825-core-blocker-fixes, November 2026. Before, the two-input
%    form ignored the global settings and 'default' used them.)
%
% EXAMPLE:
%    paramStructure.saveInput = 'LPproblem.mat';
%    paramStructure.printLevel = 1;
%    [printLevel, saveInput] = getCobraSolverParams('LP', {'printLevel', 'saveInput'}, paramStructure);
%
%    %Example using default values
%    [printLevel, saveInput] = getCobraSolverParams('LP', {'printLevel','saveInput'}, 'default');
%
% .. Authors:
%       - Richard Que (12/01/2009)
%       - Ronan (16/07/2013) default MPS paramStructure are no longer global variables

if ~exist('paramNames','var') || isempty(paramNames)
    %get the names of all the parameters
    defaultParamNames = getCobraSolverParamsOptionsForType(problemType);
else
    if ~iscell(paramNames)
        paramNames = {paramNames};
    end
end
if exist('paramStructure','var')
    % a third input: the structure is returned as the final output
    returnStructure = 1;
    % the global settings are used unless the defaults set within this script are asked for
    useGlobals = ~(ischar(paramStructure) && strcmp(paramStructure,'default'));
    if isstruct(paramStructure)
        paramStructureOut = paramStructure;
    end
else
    % no third input: no structure output, but the global settings are used
    returnStructure = 0;
    useGlobals = 1;
    paramStructure=[];
end

% Persistence will make names specific to one type of solver.
% Default Values
% For descriptions of the different settings please have a look at 
% getCobraSolverParamsOptionsForType

% %These default tolerances are based on the default values for the Gurobi LP
% %solver. Do not change them without first consulting with other developers.
% %https://www.gurobi.com/documentation/9.0/refman/parameters.html
% % (primal) feasibility tolerance
% changeCobraSolverParams('LP', 'feasTol', 1e-6);
% % (dual) optimality tolerance
% changeCobraSolverParams('LP', 'optTol', 1e-6);
% 
% % (primal) feasibility tolerance
% changeCobraSolverParams('EP', 'feasTol', 1e-8);
% % (dual) optimality tolerance
% changeCobraSolverParams('EP', 'optTol', 1e-12);

%These default tolerances are based on the default values for the Gurobi LP solver
%https://www.gurobi.com/documentation/9.0/refman/parameters.html
valDef.feasTol = 1e-6; % (primal) feasibility tolerance
valDef.optTol = 1e-6;  % (dual) optimality tolerance

% solver noise in an optimal primal solution is returned as exact zeros (zeroSolutionNoise);
% LP, QP, CLP, MILP, MIQP. Behaviour change (2026): on by default, 0 restores the solver's vector.
valDef.zeroNoise = 1;
% 1 = an LP solution must be basic (vertex); see solveCobraLP. LP only.
valDef.basicSolution = 0;

valDef.objTol = 1e-6; % this should be used only when comparing the values of two objective functions

valDef.minNorm = [];

valDef.printLevel = 0;
valDef.verify = 0;

valDef.primalOnly = 0;

valDef.timeLimit = 1e36; 
valDef.iterationLimit = 1000;

valDef.logFile = []; %log file should be empty to avoid creating it by default
valDef.saveInput = [];
valDef.problemType = problemType;
valDef.debug = 0;
valDef.lifting = 0;
valDef.multiscale=0;  % true if problem is multiscale

% tolerances
valDef.intTol = 1e-12;
valDef.relMipGapTol = 1e-12;
valDef.absMipGapTol = 1e-12;
valDef.NUMERICALEMPHASIS = 1;    

switch problemType
    case 'LP'
        parametersGlobal = CobraSolverState.getParams('LP');
    case 'QP'
        parametersGlobal = CobraSolverState.getParams('QP');
    case 'MILP'
        parametersGlobal = CobraSolverState.getParams('MILP');
    case 'EP'
        parametersGlobal = CobraSolverState.getParams('EP');
        valDef.feasTol = 1e-6; % (primal) feasibility tolerance
        valDef.optTol = 1e-6;  % (dual) optimality tolerance
        valDef.solver='mosek';

    case 'CLP'
        % This is never used elsewhere except for parameter setting loop
        % for backward compatibility
        parametersGlobal = CobraSolverState.getParams('CLP');

        valDef.feasTol = 1e-6; % (primal) feasibility tolerance
        valDef.optTol = 1e-6;  % (dual) optimality tolerance
        valDef.solver='mosek';
    case 'MIQP'
        parametersGlobal = CobraSolverState.getParams('MIQP');
    case 'NLP'
        parametersGlobal = CobraSolverState.getParams('NLP');
    otherwise
        display('Unrecognized solver type')
        return;
end

if exist('defaultParamNames','var')
    % set parameter structure values to default, unless they are overridden by paramStructure
    for i=1:length(defaultParamNames)
        if isfield(valDef,defaultParamNames{i})
            %structure of default parameter values
            paramStructureOut.(defaultParamNames{i})=valDef.(defaultParamNames{i});
        end
    end
end

varargout = cell(1, numel(paramNames));
paramNames = columnVector(paramNames);
for i=1:length(paramNames)
    % first set each value to default
    if isfield(valDef,paramNames{i})
        %list of default parameter values 
        varargout{i} = valDef.(paramNames{i});
        %structure of default parameter values
        paramStructureOut.(paramNames{i})= valDef.(paramNames{i});
    end

    if useGlobals
        % second set values to global values
        if isfield(parametersGlobal,paramNames{i})
            %list of default parameter values 
            varargout{i} = parametersGlobal.(paramNames{i});
            %structure of default parameter values
            paramStructureOut.(paramNames{i})=parametersGlobal.(paramNames{i});
        end
    end
    % third set values to specified values in paramStructure (isfield is false when
    % paramStructure is [] or a text such as 'default')
    if isfield(paramStructure,paramNames{i})
        varargout{i} = paramStructure.(paramNames{i});
        %structure of default parameter values
        paramStructureOut.(paramNames{i})=paramStructure.(paramNames{i});
    end
end
if returnStructure
    varargout{length(paramNames)+1}=paramStructureOut;
end
end

