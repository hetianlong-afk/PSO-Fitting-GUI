function data = readPSOInputData(wakeFile, impedanceFile, settings)
% Internal processing note.
%
% Internal processing note.
% Internal processing note.
% Internal processing note.
% Internal processing note.
%
% Internal processing note.
% Internal processing note.
% Internal processing note.
%
% Internal processing note.
% Internal processing note.
% Internal processing note.
%
% Internal processing note.
% Internal processing note.
% Internal processing note.
%   impedance：Ω

arguments
    wakeFile (1,:) char
    impedanceFile (1,:) char
    settings struct
end

if ~isfile(wakeFile)
    error('Wake file does not exist: %s', wakeFile);
end
if ~isfile(impedanceFile)
    error('Impedance file does not exist: %s', impedanceFile);
end

headerLines = getfieldWithDefault(settings, 'headerLines', 3);
impedanceHeaderLines = getfieldWithDefault(settings, 'impedanceHeaderLines', headerLines);

wakeXUnit = getfieldWithDefault(settings, 'wakeXUnit', 'mm');
wakeYUnit = getfieldWithDefault(settings, 'wakeYUnit', 'V/pC');

impFreqUnit = getfieldWithDefault(settings, 'impedanceFreqUnit', 'GHz');
impYUnit = getfieldWithDefault(settings, 'impedanceYUnit', 'Ω');

direction = lower(string(getfieldWithDefault(settings, 'direction', 'transverse')));
offset_m = getfieldWithDefault(settings, 'offset_m', 1);

if strcmp(direction, "transverse") && offset_m <= 0
    error('Transverse offset must be greater than 0.');
end

wakeMat = readmatrix(wakeFile, 'NumHeaderLines', headerLines);
impMat  = readmatrix(impedanceFile, 'NumHeaderLines', impedanceHeaderLines);

wakeMat = wakeMat(all(isfinite(wakeMat(:,1:min(2,end))), 2), :);
impMat  = impMat(all(isfinite(impMat(:,1:min(2,end))), 2), :);

if size(wakeMat,2) < 2
    error('The wake file must contain at least two data columns.');
end
if size(impMat,2) < 2
    error('The impedance file must contain at least two data columns.');
end

% ============================================================
% Internal processing note.
% ============================================================
wakeScaleToM = unitScaleLength(wakeXUnit);
sRawInput = wakeMat(:,1);
s_m_unsorted = sRawInput * wakeScaleToM;

% ============================================================
% Internal processing note.
% ============================================================
wakeScaleToVpC = unitScaleWakeToVpC(wakeYUnit);
wake_VpC_unsorted = wakeMat(:,2) * wakeScaleToVpC;

% ============================================================
% Internal processing note.
% ============================================================
if strcmp(direction, "transverse")
    wakeValue_unsorted = wake_VpC_unsorted ./ offset_m;
    wakeValueUnit = 'V/pC/m';
else
    wakeValue_unsorted = wake_VpC_unsorted;
    wakeValueUnit = 'V/pC';
end

% Internal processing note.
[sWake, wakeOrder] = sort(s_m_unsorted);
wakeValue = wakeValue_unsorted(wakeOrder);

% ============================================================
% Internal processing note.
% ============================================================
impScaleToHz = unitScaleFrequency(impFreqUnit);
fRawInput = impMat(:,1);
f_Hz_unsorted = fRawInput * impScaleToHz;

% ============================================================
% ============================================================
% Internal processing note.
%
% Internal processing note.
% Internal processing note.
% Internal processing note.
% ============================================================
impScaleToOhm = unitScaleImpedanceToOhm(impYUnit);
impComponent = string(getfieldWithDefault(settings, 'impedanceComponent', 'Real'));
switch lower(strtrim(impComponent))
    case {"real", "rez"}
        impComponent = "Real";
    case {"abs", "magnitude", "absolute"}
        impComponent = "Abs";
end

nImpCol = size(impMat, 2);

originalZreal = [];
originalZimag = [];
originalZabs  = [];

if nImpCol >= 4
    % Internal processing note.
    Zreal_input = impMat(:,2);
    Zimag_input = impMat(:,3);
    % Internal processing note.
    % Internal processing note.
    Zabs_input = hypot(Zreal_input, Zimag_input);

    switch impComponent
        case "Real"
            impValue_unsorted = Zreal_input * impScaleToOhm;
            impValueName = 'ReZ';

        case "Abs"
            % Internal processing note.
            % Internal processing note.
            impValue_unsorted = Zabs_input * impScaleToOhm;
            impValueName = 'AbsZ';

        otherwise
            error('Unknown impedance component: %s. Supported options are Real and Magnitude.', impComponent);
    end

    originalZreal = Zreal_input;
    originalZimag = Zimag_input;
    originalZabs  = Zabs_input;

elseif nImpCol == 3
    % Internal processing note.
    Zreal_input = impMat(:,2);
    Zimag_input = impMat(:,3);
    Zabs_input  = hypot(Zreal_input, Zimag_input);

    switch impComponent
        case "Real"
            impValue_unsorted = Zreal_input * impScaleToOhm;
            impValueName = 'ReZ';

        case "Abs"
            impValue_unsorted = Zabs_input * impScaleToOhm;
            impValueName = 'AbsZ';

        otherwise
            error('Unknown impedance component: %s. Supported options are Real and Magnitude.', impComponent);
    end

    originalZreal = Zreal_input;
    originalZimag = Zimag_input;
    originalZabs  = Zabs_input;

elseif nImpCol == 2
    % Internal processing note.
    Zabs_input = abs(impMat(:,2));  % Internal processing note.

    impValue_unsorted = Zabs_input * impScaleToOhm;
    impValueName = 'AbsZ';
    impComponent = "Abs";

    originalZreal = [];
    originalZimag = [];
    originalZabs  = Zabs_input;

else
    error('The impedance file must contain at least two data columns.');
end
% Internal processing note.
[fImp, impOrder] = sort(f_Hz_unsorted);
impValue = impValue_unsorted(impOrder);

% ============================================================
% Internal processing note.
% ============================================================
data = struct();
data.wakeFile = wakeFile;
data.impedanceFile = impedanceFile;
data.wakeRaw = struct();
data.impedanceRaw = struct();

% Internal processing note.
data.wakeRaw.s_m = sWake(:);
data.wakeRaw.s_mm = sWake(:) / 1e-3;
data.wakeRaw.value = wakeValue(:);
data.wakeRaw.valueUnit = wakeValueUnit;

data.wakeRaw.originalX = wakeMat(wakeOrder,1);
data.wakeRaw.originalXUnit = wakeXUnit;
data.wakeRaw.originalValue = wakeMat(wakeOrder,2);
data.wakeRaw.originalValueUnit = wakeYUnit;

% Internal processing note.
data.impedanceRaw.f_Hz = fImp(:);
data.impedanceRaw.f_GHz = fImp(:) / 1e9;
data.impedanceRaw.value = impValue(:);
data.impedanceRaw.valueUnit = 'Ω';
data.impedanceRaw.valueName = impValueName;
data.impedanceRaw.component = char(impComponent);

data.impedanceRaw.originalF = impMat(impOrder,1);
data.impedanceRaw.originalFUnit = impFreqUnit;
data.impedanceRaw.originalValue = impMat(impOrder,2);
data.impedanceRaw.originalValueUnit = impYUnit;

% Internal processing note.
% Internal processing note.
if ~isempty(originalZreal)
    data.impedanceRaw.originalZreal = originalZreal(impOrder);
    data.impedanceRaw.originalZimag = originalZimag(impOrder);
else
    data.impedanceRaw.originalZreal = [];
    data.impedanceRaw.originalZimag = [];
end

if ~isempty(originalZabs)
    data.impedanceRaw.originalZabs = originalZabs(impOrder);
else
    data.impedanceRaw.originalZabs = [];
end

% Internal processing note.
data.direction = char(direction);
data.offset_m = offset_m;

% ============================================================
% Internal processing note.
% ============================================================
data.unitMessage = buildUnitMessage(settings, wakeValueUnit);

end

% Internal processing note.

function scale = unitScaleWakeToVpC(unitName)
unitName = strtrim(string(unitName));

switch unitName
    case "V/pC"
        scale = 1;
    case "V/C"
        % 1 V/C = 1e-12 V/pC
        scale = 1e-12;
    otherwise
        error('Unknown wake-amplitude unit: %s. Supported units are V/pC and V/C.', unitName);
end
end

function scale = unitScaleImpedanceToOhm(unitName)
unitName = strtrim(string(unitName));

switch unitName
    case "Ω"
        scale = 1;
    case "mΩ"
        scale = 1e-3;
    case "kΩ"
        scale = 1e3;
    case "MΩ"
        scale = 1e6;
    otherwise
        error('Unknown impedance unit: %s. Supported units are Ω, mΩ, kΩ, and MΩ.', unitName);
end
end

function msg = buildUnitMessage(settings, wakeValueUnit)
wakeXUnit = string(getfieldWithDefault(settings, 'wakeXUnit', 'mm'));
wakeYUnit = string(getfieldWithDefault(settings, 'wakeYUnit', 'V/pC'));
impFreqUnit = string(getfieldWithDefault(settings, 'impedanceFreqUnit', 'GHz'));
impYUnit = string(getfieldWithDefault(settings, 'impedanceYUnit', 'Ω'));
direction = lower(string(getfieldWithDefault(settings, 'direction', 'transverse')));

lines = strings(0,1);

% Internal processing note.
if wakeXUnit == "mm"
    lines(end+1) = "Wake position was converted from mm to the internal unit m, and mm data are retained for display.";
elseif wakeXUnit == "m"
    lines(end+1) = "Wake position was provided in m and kept as the internal unit; mm data were also generated for display.";
else
    lines(end+1) = "Wake position has been converted to the internal unit m.";
end

% Internal processing note.
if wakeYUnit == "V/C"
    lines(end+1) = "Wake amplitude was converted from V/C to V/pC.";
else
    lines(end+1) = "Wake amplitude was provided in V/pC.";
end

% Internal processing note.
if strcmp(direction, "transverse")
    offsetValue = getfieldWithDefault(settings, 'offsetValue', NaN);
    offsetUnit = string(getfieldWithDefault(settings, 'offsetUnit', 'm'));

    if isfinite(offsetValue)
        lines(end+1) = sprintf("Transverse fitting is selected. The wake has been normalized by offset = %.6g %s, and the backend unit is %s.", ...
            offsetValue, offsetUnit, wakeValueUnit);
    else
        lines(end+1) = sprintf("Transverse fitting is selected. The wake has been normalized by the transverse offset, and the backend unit is %s.", wakeValueUnit);
    end
else
    lines(end+1) = sprintf("Longitudinal fitting is selected. The backend wake unit is %s.", wakeValueUnit);
end

% Internal processing note.
if impFreqUnit == "GHz"
    lines(end+1) = "Impedance frequency was provided in GHz, converted to the internal unit Hz, and retained in GHz for display.";
else
    lines(end+1) = sprintf("Impedance frequency was converted from %s to the internal unit Hz, and GHz data are retained for display.", impFreqUnit);
end

% Internal processing note.
if impYUnit == "Ω"
    lines(end+1) = "Impedance amplitude was provided in Ω.";
else
    lines(end+1) = sprintf("Impedance amplitude was converted from %s to Ω.", impYUnit);
end

impComponent = string(getfieldWithDefault(settings, 'impedanceComponent', 'Real'));

switch impComponent
    case "Real"
        lines(end+1) = "Impedance peak detection and fitting comparison will use the real part, ReZ.";
    case "Abs"
        lines(end+1) = "Impedance peak detection and fitting comparison will use the magnitude, |Z|.";
end

msg = strjoin(lines, newline);
end

function out = getfieldWithDefault(s, fieldName, defaultValue)
if isfield(s, fieldName)
    out = s.(fieldName);
else
    out = defaultValue;
end
end