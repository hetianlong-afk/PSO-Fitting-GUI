function result = computeBroadbandFactors(data, settings)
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

direction = lower(string(settings.direction));

if isfield(settings, 'sigmaZList_m') && ~isempty(settings.sigmaZList_m)
    sigmaZList_m = settings.sigmaZList_m(:);
else
    sigmaZList_m = settings.sigmaZ_m;
end

sigmaZList_m = sigmaZList_m(:);
sigmaZList_m = sigmaZList_m(isfinite(sigmaZList_m) & sigmaZList_m > 0);

if isempty(sigmaZList_m)
    error('The bunch-length list is empty; broadband factors cannot be calculated.');
end

if strcmp(direction, "longitudinal")
    if ~isfield(settings, 'f0_Hz') || isempty(settings.f0_Hz) || ...
            ~isfinite(settings.f0_Hz) || settings.f0_Hz <= 0
        error('A valid base frequency f0_Hz is required to calculate the longitudinal effective impedance.');
    end
    f0_Hz = settings.f0_Hz;
else
    f0_Hz = NaN;
end

f_Hz = data.impedanceRaw.f_Hz(:);

if ~isfield(data.impedanceRaw, 'originalZreal') || isempty(data.impedanceRaw.originalZreal) || ...
   ~isfield(data.impedanceRaw, 'originalZimag') || isempty(data.impedanceRaw.originalZimag)
    error('Broadband-factor calculation requires ReZ and ImZ. The impedance file must have at least three columns: f, ReZ, ImZ.');
end

ReZ = data.impedanceRaw.originalZreal(:);
ImZ = data.impedanceRaw.originalZimag(:);

% Internal processing note.
impUnit = getfieldWithDefaultLocal(settings, 'impedanceYUnit', 'Ω');
scaleToOhm = unitScaleImpedanceToOhmLocal(impUnit);

ReZ = ReZ .* scaleToOhm;
ImZ = ImZ .* scaleToOhm;

mask = isfinite(f_Hz) & isfinite(ReZ) & isfinite(ImZ) & f_Hz > 0;
f_Hz = f_Hz(mask);
ReZ = ReZ(mask);
ImZ = ImZ(mask);

if numel(f_Hz) < 2
    error('Not enough valid impedance data points to calculate broadband factors.');
end

[f_Hz, order] = sort(f_Hz);
ReZ = ReZ(order);
ImZ = ImZ(order);

% Internal processing note.
[f_Hz, uniqueIdx] = unique(f_Hz, 'stable');
ReZ = ReZ(uniqueIdx);
ImZ = ImZ(uniqueIdx);

df = diff(f_Hz);
validStep = [true; df > 0 & isfinite(df)];
f_Hz = f_Hz(validStep);
ReZ = ReZ(validStep);
ImZ = ImZ(validStep);

if numel(f_Hz) < 2
    error('Not enough valid impedance data points after removing duplicate frequencies.');
end

nSigma = numel(sigmaZList_m);

lossFactor_VpC = NaN(nSigma,1);
effectiveImpedance_mOhm = NaN(nSigma,1);
effectiveImpedance_Ohm = NaN(nSigma,1);
kickFactor_VpC_per_m = NaN(nSigma,1);

for k = 1:nSigma
    sigmaZ_m = sigmaZList_m(k);

    switch direction
        case "longitudinal"
            lossFactor_VpC(k) = longImpedanceToLossFactorLocal(sigmaZ_m, f_Hz, ReZ);

            effectiveImpedance_mOhm(k) = longEffectiveImpedanceLocal(sigmaZ_m, f0_Hz, f_Hz, ImZ);
            effectiveImpedance_Ohm(k) = effectiveImpedance_mOhm(k) * 1e-3;

        case "transverse"
            kickFactor_VpC_per_m(k) = transImpedanceToKickFactorLocal(sigmaZ_m, f_Hz, ImZ);

        otherwise
            error('Unknown direction: %s.', direction);
    end
end

result = struct();
result.calculated = true;
result.direction = char(direction);
result.sigmaZ_m = sigmaZList_m(:);
result.sigmaZ_mm = sigmaZList_m(:) * 1e3;
result.f0_Hz = f0_Hz;

result.lossFactor_VpC = lossFactor_VpC;
result.effectiveImpedance_mOhm = effectiveImpedance_mOhm;
result.effectiveImpedance_Ohm = effectiveImpedance_Ohm;
result.kickFactor_VpC_per_m = kickFactor_VpC_per_m;
end

function Zeff_mOhm = longEffectiveImpedanceLocal(sigmaz, f0, fre, imp_long)
% Internal processing note.
% Internal processing note.
% Internal processing note.

c = 299792458;
B = (sigmaz/c)^2;

powerspectral = exp(-(2*pi*fre).^2 * B);
Numerator = imp_long .* (f0 ./ fre) .* powerspectral;

% Internal processing note.
fre_0 = linspace(fre(1), fre(end), 2e6);

numInterp = interp1(fre, Numerator, fre_0, 'linear', 'extrap');
denInterp = interp1(fre, powerspectral, fre_0, 'linear', 'extrap');

Zeff_mOhm = sum(numInterp) ./ sum(denInterp) * 1e3;
end

function kLoss_VpC = longImpedanceToLossFactorLocal(sigmaz, fre, imp_real)
% Internal processing note.
% Internal processing note.

fre = fre(:);
imp_real = imp_real(:);

mask = isfinite(fre) & isfinite(imp_real) & fre > 0;
fre = fre(mask);
imp_real = imp_real(mask);

[fre, order] = sort(fre);
imp_real = imp_real(order);

% Internal processing note.
[fre, ia] = unique(fre, 'stable');
imp_real = imp_real(ia);

omega = fre(:).' * 2*pi;
imp_real = imp_real(:).';

domega = omega(2:end) - omega(1:end-1);
valid = isfinite(domega) & abs(domega) > 0;

if ~any(valid)
    kLoss_VpC = NaN;
    return;
end

ki = (imp_real(2:end) - imp_real(1:end-1)) ./ domega;
bi = imp_real(1:end-1) - ki .* omega(1:end-1);

c = 299792458;
B = (sigmaz/c)^2;

eta = sqrt(B) * omega;
erf_eta = erf(eta);
exp_Bwi = exp(-B * omega.^2);

coef1 = ki / 2 / B;
coef2 = bi / 2 * sqrt(pi / B);

term = coef1 .* (exp_Bwi(1:end-1) - exp_Bwi(2:end)) + ...
       coef2 .* (erf_eta(2:end) - erf_eta(1:end-1));

term = term(valid);
term = term(isfinite(term));

if isempty(term)
    kLoss_VpC = NaN;
    return;
end

kLoss = 1/pi * sum(term);

% V/C -> V/pC
kLoss_VpC = kLoss / 1e12;
end

function kf_VpC_per_m = transImpedanceToKickFactorLocal(sigmaz, fre, imp_trans)
% Internal processing note.
% Internal processing note.
% Internal processing note.

fre = fre(:);
imp_trans = imp_trans(:);

mask = isfinite(fre) & isfinite(imp_trans) & fre > 0;
fre = fre(mask);
imp_trans = imp_trans(mask);

[fre, order] = sort(fre);
imp_trans = imp_trans(order);

% Internal processing note.
[fre, ia] = unique(fre, 'stable');
imp_trans = imp_trans(ia);

omega = fre(:).' * 2*pi;
imp_trans = imp_trans(:).';

domega = omega(2:end) - omega(1:end-1);
valid = isfinite(domega) & abs(domega) > 0;

if ~any(valid)
    kf_VpC_per_m = NaN;
    return;
end

ki = (imp_trans(2:end) - imp_trans(1:end-1)) ./ domega;
bi = imp_trans(1:end-1) - ki .* omega(1:end-1);

c = 299792458;
B = (sigmaz/c)^2;

eta = sqrt(B) * omega;
erf_eta = erf(eta);
exp_Bwi = exp(-B * omega.^2);

coef1 = ki / 2 / B;
coef2 = bi / 2 * sqrt(pi / B);

term = coef1 .* (exp_Bwi(1:end-1) - exp_Bwi(2:end)) + ...
       coef2 .* (erf_eta(2:end) - erf_eta(1:end-1));

% Internal processing note.
term = term(valid);
term = term(isfinite(term));

if isempty(term)
    kf_VpC_per_m = NaN;
    return;
end

kf = 1/pi * sum(term);

% V/C/m -> V/pC/m
kf_VpC_per_m = kf / 1e12;
end

function scale = unitScaleImpedanceToOhmLocal(unitName)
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

function val = getfieldWithDefaultLocal(s, name, defaultVal)
if isstruct(s) && isfield(s, name) && ~isempty(s.(name))
    val = s.(name);
else
    val = defaultVal;
end
end