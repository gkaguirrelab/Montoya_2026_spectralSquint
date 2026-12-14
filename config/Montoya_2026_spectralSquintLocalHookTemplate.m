function Montoya_2026_spectralSquintLocalHook

%  Montoya_2026_spectralSquintLocalHook
%
% As part of the setup process, ToolboxToolbox will copy this file to your
% ToolboxToolbox localToolboxHooks directory (minus the "Template" suffix).
% The defalt location for this would be
%   ~/localToolboxHooks/Montoya_2026_spectralSquintLocalHook.m
%
% Each time you run tbUseProject('Montoya_2026_spectralSquint'), ToolboxToolbox will
% execute your local copy of this file to do setup.
%
% You should edit your local copy with values that are correct for your
% local machine, for example the output directory location.
%


% Say hello.
projectName = 'Montoya_2026_spectralSquint';

% Delete any old prefs
if (ispref(projectName))
    rmpref(projectName);
end

% Get the DropBox path
dropboxBaseDir = '';
if ismac
    dbJsonConfigFile = '~/.dropbox/info.json';
    fid = fopen(dbJsonConfigFile);
    if fid == -1
        warning('DropBox does not appear to be installed on this computer')
    else
        raw = fread(fid,inf);
        str = char(raw');
        fclose(fid);
        val = jsondecode(str);
        dropboxBaseDir = val.business.path;
    end
else
    error('Need to set up DropBox path finding for non-Mac machine')
end

% Set the prefs
setpref(projectName,'dropboxBaseDir',dropboxBaseDir); % main directory path 

% Set the default cal directory to the current project
calLocalData = fullfile(tbLocateProjectSilent(projectName),'cal');
setpref('combiLEDToolbox','CalDataFolder',calLocalData);


end