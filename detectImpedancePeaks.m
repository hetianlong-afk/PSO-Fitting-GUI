function peakInfo = detectImpedancePeaks(f_Hz, Z, peakSettings)
% Internal processing note.

arguments
    f_Hz (:,1) double
    Z (:,1) double
    peakSettings struct
end

minPeakHeight = getfieldWithDefault(peakSettings, 'minPeakHeight', []);
minPeakDistance = getfieldWithDefault(peakSettings, 'minPeakDistance', 1);
freqMin_Hz = getfieldWithDefault(peakSettings, 'freqMin_Hz', -inf);
freqMax_Hz = getfieldWithDefault(peakSettings, 'freqMax_Hz', inf);
deleteFirstN = getfieldWithDefault(peakSettings, 'deleteFirstN', 0);
maxPeaks = getfieldWithDefault(peakSettings, 'maxPeaks', inf);

mask = f_Hz >= freqMin_Hz & f_Hz <= freqMax_Hz & isfinite(f_Hz) & isfinite(Z);
fSub = f_Hz(mask);
ZSub = Z(mask);
idxSubGlobal = find(mask);

if isempty(fSub)
    peakInfo = emptyPeakInfo();
    return;
end

args = {'MinPeakDistance', max(1, round(minPeakDistance))};
if ~isempty(minPeakHeight) && isfinite(minPeakHeight)
    args = [args, {'MinPeakHeight', minPeakHeight}]; %#ok<AGROW>
end

[pks, locsSub] = findpeaks(ZSub, args{:});
locsGlobal = idxSubGlobal(locsSub);

% Internal processing note.
[~, order] = sort(f_Hz(locsGlobal));
pks = pks(order);
locsGlobal = locsGlobal(order);

if deleteFirstN > 0 && numel(locsGlobal) > 0
    nDelete = min(deleteFirstN, numel(locsGlobal));
    locsGlobal(1:nDelete) = [];
    pks(1:nDelete) = [];
end

if isfinite(maxPeaks) && maxPeaks > 0 && numel(locsGlobal) > maxPeaks
    locsGlobal = locsGlobal(1:maxPeaks);
    pks = pks(1:maxPeaks);
end

n = numel(locsGlobal);
peakInfo = struct();
peakInfo.id = (1:n).';
peakInfo.index = locsGlobal(:);
peakInfo.frequency_Hz = f_Hz(locsGlobal(:));
peakInfo.value = pks(:);
peakInfo.use = true(n,1);
peakInfo.status = repmat("Use", n, 1);
end

function peakInfo = emptyPeakInfo()
peakInfo = struct('id', [], 'index', [], 'frequency_Hz', [], 'value', [], 'use', [], 'status', strings(0,1));
end

function out = getfieldWithDefault(s, fieldName, defaultValue)
if isfield(s, fieldName)
    out = s.(fieldName);
else
    out = defaultValue;
end
end
