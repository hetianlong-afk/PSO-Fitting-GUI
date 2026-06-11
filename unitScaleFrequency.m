function scale = unitScaleFrequency(unitName)
% Internal processing note.
unitName = lower(strtrim(string(unitName)));
switch unitName
    case "hz"
        scale = 1;
    case "khz"
        scale = 1e3;
    case "mhz"
        scale = 1e6;
    case "ghz"
        scale = 1e9;
    otherwise
        error('Unknown frequency unit: %s. Supported units are Hz, kHz, MHz, and GHz.', unitName);
end
end
