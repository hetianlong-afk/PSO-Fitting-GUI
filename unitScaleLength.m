function scale = unitScaleLength(unitName)
% Internal processing note.
unitName = lower(strtrim(string(unitName)));
switch unitName
    case "m"
        scale = 1;
    case "cm"
        scale = 1e-2;
    case "mm"
        scale = 1e-3;
    otherwise
        error('Unknown length unit: %s. Supported units are m, cm, and mm.', unitName);
end
end
