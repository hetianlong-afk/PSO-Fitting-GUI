function [result, settings, ok, message] = loadPSOResults(saveFolder)
% Internal processing note.
result = [];
settings = [];
ok = false;
message = '';

configFile = fullfile(saveFolder, 'config.mat');
if ~isfile(configFile)
    message = 'config.mat was not found.';
    return;
end

try
    S = load(configFile, 'config');
    config = S.config;
    result = config.result;
    settings = config.settings;
    ok = true;
catch ME
    message = ME.message;
end
end
