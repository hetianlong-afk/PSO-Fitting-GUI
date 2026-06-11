function [impFile, info] = wakeFileToImpedanceFile(wakeFile, settings)
% Internal processing note.
%
% Internal processing note.
% Internal processing note.
% Internal processing note.
%
% Internal processing note.
%   Frequency_GHz    ReZ_Ohm    ImZ_Ohm    AbsZ_Ohm
%
% Internal processing note.
%   s      -> m
%   Wp     -> V/pC
% Internal processing note.
% Internal processing note.
% Internal processing note.
% Internal processing note.

arguments
    wakeFile (1,:) char
    settings struct
end

if ~isfile(wakeFile)
    error('Wake file does not exist: %s', wakeFile);
end

headerLines = getfieldWithDefaultLocal(settings, 'headerLines', 3);
wakeXUnit = getfieldWithDefaultLocal(settings, 'wakeXUnit', 'mm');
wakeYUnit = getfieldWithDefaultLocal(settings, 'wakeYUnit', 'V/pC');
direction = lower(string(getfieldWithDefaultLocal(settings, 'direction', 'transverse')));
offset_m = getfieldWithDefaultLocal(settings, 'offset_m', 1);
sigmaZ_m = getfieldWithDefaultLocal(settings, 'sigmaZ_m', 50e-3);
wakePointCount = getfieldWithDefaultLocal(settings, 'convertWakePointCount', 10000);
pointCount = getfieldWithDefaultLocal(settings, 'convertFreqPointCount', 10000);
adaptivePeakCount = getfieldWithDefaultLocal(settings, 'adaptivePeakCount', 5);
adaptiveRefineFactor = getfieldWithDefaultLocal(settings, 'adaptiveRefineFactor', 50);
adaptiveHalfWidthBins = getfieldWithDefaultLocal(settings, 'adaptiveHalfWidthBins', 10);
adaptiveMaxFreqPointCount = getfieldWithDefaultLocal(settings, 'adaptiveMaxFreqPointCount', 20000);

adaptivePeakCount = max(1, round(adaptivePeakCount));
adaptiveRefineFactor = max(2, round(adaptiveRefineFactor));
adaptiveHalfWidthBins = max(1, round(adaptiveHalfWidthBins));
adaptiveMaxFreqPointCount = max(pointCount, round(adaptiveMaxFreqPointCount));

if sigmaZ_m <= 0 || ~isfinite(sigmaZ_m)
    error('Bunch length must be greater than 0.');
end

if strcmp(direction, "transverse") && (~isfinite(offset_m) || offset_m <= 0)
    error('Transverse offset must be greater than 0.');
end

wakePointCount = round(wakePointCount);
if wakePointCount < 100
    wakePointCount = 100;
end

pointCount = round(pointCount);
if pointCount < 100
    pointCount = 100;
end

% ============================================================
% Internal processing note.
% ============================================================
wakeMat = readmatrix(wakeFile, 'NumHeaderLines', headerLines);
wakeMat = wakeMat(all(isfinite(wakeMat(:,1:min(2,end))), 2), :);

if size(wakeMat,2) < 2
    error('The wake file must contain at least two data columns.');
end

% ============================================================
% 2. s -> m
% ============================================================
s_m_unsorted = wakeMat(:,1) * unitScaleLength(wakeXUnit);

% ============================================================
% 3. Wp -> V/pC
% ============================================================
wake_VpC_unsorted = wakeMat(:,2) * unitScaleWakeToVpC(wakeYUnit);

% ============================================================
% Internal processing note.
% ============================================================
if strcmp(direction, "transverse")
    wake_standard_unsorted = wake_VpC_unsorted ./ offset_m;
    wakeUnitAfterDirection = 'V/pC/m';
else
    wake_standard_unsorted = wake_VpC_unsorted;
    wakeUnitAfterDirection = 'V/pC';
end

% Internal processing note.
[s_m, order] = sort(s_m_unsorted(:));
W_VpC = wake_standard_unsorted(order);

[s_m, uniqueIdx] = unique(s_m, 'stable');
W_VpC = W_VpC(uniqueIdx);

if numel(s_m) < 2
    error('Not enough valid wake data points; at least two points are required.');
end

if any(diff(s_m) <= 0)
    error('Wake coordinates must be strictly increasing.');
end

% ============================================================
% Internal processing note.
% ============================================================
sMin = min(s_m);
sMax = max(s_m);

if ~isfinite(sMin) || ~isfinite(sMax) || sMax <= sMin
    error('Invalid wake-coordinate range; uniform interpolation cannot be performed.');
end

s_uniform = linspace(sMin, sMax, wakePointCount).';
W_uniform = interp1(s_m, W_VpC, s_uniform, 'linear');

% Internal processing note.
s_m = s_uniform;
W_VpC = W_uniform;

% ============================================================
% Internal processing note.
% ============================================================
c0 = 299792458;

% 1 V/pC = 1e12 V/C
% Internal processing note.
% Internal processing note.
W_SI = W_VpC .* 1e12;

% Internal processing note.
t_s = s_m ./ c0;

% ============================================================
% Internal processing note.
% Internal processing note.
% ============================================================
fMin_Hz = 1e3;  % Internal processing note.
fMax_Hz = c0 / (3 * sigmaZ_m);

if ~isfinite(fMax_Hz) || fMax_Hz <= fMin_Hz
    error('The frequency range calculated from the bunch length is invalid.');
end

% ============================================================
% Internal processing note.
% ============================================================
f_Hz_first = linspace(fMin_Hz, fMax_Hz, pointCount).';

Z_first = computeImpedanceForFrequencyGrid( ...
    direction, s_m, t_s, W_SI, f_Hz_first, sigmaZ_m);

Zabs_first = hypot(real(Z_first), imag(Z_first));

% ============================================================
% Internal processing note.
% ============================================================
[p, n, ~] = fileparts(wakeFile);

sigmaValue = getfieldWithDefaultLocal(settings, 'sigmaZ', sigmaZ_m);
sigmaUnit = string(getfieldWithDefaultLocal(settings, 'sigmaZUnit', 'm'));
sigmaTag = sprintf('%.6g%s', sigmaValue, sigmaUnit);
sigmaTag = regexprep(sigmaTag, '[^\w\.-]', '');

if strcmp(direction, "transverse")
    dirTag = 'transverse';
else
    dirTag = 'longitudinal';
end

firstImpFile = fullfile(p, sprintf('%s_impedance_from_wake_%s_sigmaZ_%s_pass1_uniform.txt', ...
    n, dirTag, sigmaTag));

writeImpedanceTxt(firstImpFile, f_Hz_first, Z_first);

% ============================================================
% Internal processing note.
% ============================================================
baseDf = median(diff(f_Hz_first));

peakFreq_Hz = selectHighestPeakFrequencies( ...
    f_Hz_first, Zabs_first, adaptivePeakCount);

f_Hz_second = buildRefinedFrequencyGrid( ...
    f_Hz_first, peakFreq_Hz, baseDf, ...
    adaptiveRefineFactor, adaptiveHalfWidthBins, ...
    adaptiveMaxFreqPointCount);

% ============================================================
% Internal processing note.
% ============================================================
Z_second = computeImpedanceForFrequencyGrid( ...
    direction, s_m, t_s, W_SI, f_Hz_second, sigmaZ_m);

% ============================================================
% Internal processing note.
% ============================================================
secondImpFile = fullfile(p, sprintf('%s_impedance_from_wake_%s_sigmaZ_%s_pass2_refined.txt', ...
    n, dirTag, sigmaTag));

writeImpedanceTxt(secondImpFile, f_Hz_second, Z_second);

impFile = secondImpFile;

info = struct();
info.impFile = impFile;
info.firstImpFile = firstImpFile;
info.secondImpFile = secondImpFile;
info.fMin_Hz = fMin_Hz;
info.fMax_Hz = fMax_Hz;
info.pointCount = numel(f_Hz_second);
info.firstPointCount = numel(f_Hz_first);
info.secondPointCount = numel(f_Hz_second);
info.refinedPeakFrequencies_Hz = peakFreq_Hz(:);
info.sigmaZ_m = sigmaZ_m;
info.direction = char(direction);
info.offset_m = offset_m;
info.wakeUnitAfterDirection = wakeUnitAfterDirection;
info.wakePointCount = wakePointCount;
info.adaptiveRefineFactor = adaptiveRefineFactor;
info.adaptiveHalfWidthBins = adaptiveHalfWidthBins;
end


% ============================================================
% Internal processing note.
% ============================================================
function Z_long = longitudinalWakeToImpedanceLinear(s_m, W_SI, omega, sigmaZ_m)
% Internal processing note.
%
% Internal processing note.
% Internal processing note.
% Internal processing note.
% Internal processing note.
% Internal processing note.
%
% Z_parallel = imp_wp ./ real(imp_cg) / c

c0 = 299792458;

s_m = s_m(:);
W_SI = W_SI(:);
omega = omega(:).';

charge = 1/sqrt(2*pi)/sigmaZ_m .* exp(-s_m.^2 ./ (2*sigmaZ_m^2));

ds = diff(s_m);
if any(ds <= 0 | ~isfinite(ds))
    error('Longitudinal impedance conversion requires the wake-position array s to be strictly increasing and finite.');
end

kw = diff(W_SI).' ./ ds.';
kc = diff(charge).' ./ ds.';

imp_wp = complex(zeros(1, numel(omega)));
imp_cg = complex(zeros(1, numel(omega)));

for i = 1:numel(kw)
    si  = s_m(i);
    si1 = s_m(i+1);

    imp_wp = imp_wp + ...
        linearAntiderivativeSpace(omega, W_SI(i+1), si1, kw(i), c0) - ...
        linearAntiderivativeSpace(omega, W_SI(i),   si,  kw(i), c0);

    imp_cg = imp_cg + ...
        linearAntiderivativeSpace(omega, charge(i+1), si1, kc(i), c0) - ...
        linearAntiderivativeSpace(omega, charge(i),   si,  kc(i), c0);
end

den = real(imp_cg);

tol = eps(max(1, max(abs(den))));
bad = abs(den) < tol;
den(bad) = NaN;

Z_long = -imp_wp ./ den ./ c0;
Z_long = Z_long(:);
end

% ============================================================
% Internal processing note.
% ============================================================
function Z_trans = transverseWakeToImpedanceLinear(s_m, W_SI, omega, sigmaZ_m)
% Internal processing note.
%
% Internal processing note.
%   charge = Gaussian(s)
%   imp_wp = ∫ W(s) exp(-i omega s/c) ds
%   imp_cg = ∫ charge(s) exp(-i omega s/c) ds
%   Z_trans = 1i * imp_wp ./ real(imp_cg) / c

c0 = 299792458;

s_m = s_m(:);
W_SI = W_SI(:);
omega = omega(:).';

charge = 1/sqrt(2*pi)/sigmaZ_m .* exp(-s_m.^2 ./ (2*sigmaZ_m^2));

ds = diff(s_m);
if any(ds <= 0 | ~isfinite(ds))
    error('Transverse impedance conversion requires the wake-position array s to be strictly increasing and finite.');
end

kw = diff(W_SI).' ./ ds.';
kc = diff(charge).' ./ ds.';

imp_wp = complex(zeros(1, numel(omega)));
imp_cg = complex(zeros(1, numel(omega)));

for i = 1:numel(kw)
    si  = s_m(i);
    si1 = s_m(i+1);

    imp_wp = imp_wp + ...
        linearAntiderivativeSpace(omega, W_SI(i+1), si1, kw(i), c0) - ...
        linearAntiderivativeSpace(omega, W_SI(i),   si,  kw(i), c0);

    imp_cg = imp_cg + ...
        linearAntiderivativeSpace(omega, charge(i+1), si1, kc(i), c0) - ...
        linearAntiderivativeSpace(omega, charge(i),   si,  kc(i), c0);
end

den = real(imp_cg);

% Internal processing note.
tol = eps(max(1, max(abs(den))));
bad = abs(den) < tol;
den(bad) = NaN;

Z_trans = 1i .* imp_wp ./ den ./ c0;
Z_trans = Z_trans(:);
end

function F = linearAntiderivativeSpace(omega, yAtS, s, k, c0)
%LINEARANTIDERIVATIVESPACE
% Internal processing note.
%   integral y(x) exp(-i omega x/c) dx
%
% Internal processing note.
% Internal processing note.
%   F(s)=exp(lambda*s)*( y(s)/lambda - k/lambda^2 )

omega = omega(:).';
lambda = -1i .* omega ./ c0;

F = complex(zeros(size(lambda)));

zeroMask = abs(lambda) < eps;
nonzeroMask = ~zeroMask;

if any(zeroMask)
    b = yAtS - k*s;
    F(zeroMask) = 0.5*k*s^2 + b*s;
end

if any(nonzeroMask)
    lam = lambda(nonzeroMask);
    F(nonzeroMask) = exp(lam*s) .* (yAtS ./ lam - k ./ lam.^2);
end
end

% ============================================================
% Internal processing note.
% ============================================================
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

function out = getfieldWithDefaultLocal(s, fieldName, defaultValue)
if isstruct(s) && isfield(s, fieldName) && ~isempty(s.(fieldName))
    out = s.(fieldName);
else
    out = defaultValue;
end
end

function Z_complex = computeImpedanceForFrequencyGrid(direction, s_m, t_s, W_SI, f_Hz, sigmaZ_m) %#ok<INUSD>
% Internal processing note.
% Internal processing note.

omega = 2*pi*f_Hz(:);

switch lower(string(direction))
    case "transverse"
        Z_complex = transverseWakeToImpedanceLinear(s_m, W_SI, omega, sigmaZ_m);

    case "longitudinal"
        Z_complex = longitudinalWakeToImpedanceLinear(s_m, W_SI, omega, sigmaZ_m);

    otherwise
        error('Unknown direction: %s. Supported options are transverse and longitudinal.', direction);
end

Z_complex = Z_complex(:);
end

function writeImpedanceTxt(filename, f_Hz, Z_complex)
Z_abs = hypot(real(Z_complex), imag(Z_complex));

fid = fopen(filename, 'w');
if fid <= 0
    error('Cannot create impedance file: %s', filename);
end

fprintf(fid, 'Frequency_GHz\tReZ_Ohm\tImZ_Ohm\tAbsZ_Ohm\n');

for k = 1:numel(f_Hz)
    fprintf(fid, '%.16g\t%.16g\t%.16g\t%.16g\n', ...
        f_Hz(k)/1e9, real(Z_complex(k)), imag(Z_complex(k)), Z_abs(k));
end

fclose(fid);
end


function peakFreq_Hz = selectHighestPeakFrequencies(f_Hz, Zabs, maxPeakCount)
f_Hz = f_Hz(:);
Zabs = Zabs(:);

mask = isfinite(f_Hz) & isfinite(Zabs);
f_Hz = f_Hz(mask);
Zabs = Zabs(mask);

if isempty(f_Hz)
    peakFreq_Hz = [];
    return;
end

% Internal processing note.
try
    [pks, locs] = findpeaks(Zabs);
catch
    pks = [];
    locs = [];
end

% Internal processing note.
if isempty(pks)
    [~, idx] = max(Zabs);
    peakFreq_Hz = f_Hz(idx);
    return;
end

% Internal processing note.
[~, order] = sort(pks, 'descend');
order = order(1:min(maxPeakCount, numel(order)));

locs = locs(order);
peakFreq_Hz = sort(f_Hz(locs));
end


function f_Hz_second = buildRefinedFrequencyGrid(f_Hz_first, peakFreq_Hz, baseDf, refineFactor, halfWidthBins, maxPointCount)
f_Hz_first = f_Hz_first(:);
peakFreq_Hz = peakFreq_Hz(:);

if isempty(peakFreq_Hz) || ~isfinite(baseDf) || baseDf <= 0
    f_Hz_second = f_Hz_first;
    return;
end

fMin = min(f_Hz_first);
fMax = max(f_Hz_first);

fExtra = [];

for k = 1:numel(peakFreq_Hz)
    fp = peakFreq_Hz(k);

    if ~isfinite(fp)
        continue;
    end

    halfWidth = halfWidthBins * baseDf;

    f1 = max(fMin, fp - halfWidth);
    f2 = min(fMax, fp + halfWidth);

    if f2 <= f1
        continue;
    end

    localN = max(3, round((f2 - f1) / (baseDf / refineFactor)) + 1);
    fLocal = linspace(f1, f2, localN).';

    fExtra = [fExtra; fLocal]; %#ok<AGROW>
end

fAll = unique([f_Hz_first; fExtra]);
fAll = sort(fAll);

% Internal processing note.
if numel(fAll) > maxPointCount
    availableExtraCount = maxPointCount - numel(f_Hz_first);

    if availableExtraCount <= 0
        f_Hz_second = f_Hz_first;
        return;
    end

    fExtraUnique = setdiff(fAll, f_Hz_first);
    if numel(fExtraUnique) > availableExtraCount
        idx = round(linspace(1, numel(fExtraUnique), availableExtraCount));
        fExtraUnique = fExtraUnique(idx);
    end

    fAll = unique([f_Hz_first; fExtraUnique]);
    fAll = sort(fAll);
end

f_Hz_second = fAll(:);
end