function fitData = prepareWakeFitData(wakeRaw, fitSettings)
% Internal processing note.
%
% Internal processing note.
% Internal processing note.
% Internal processing note.
%
% Internal processing note.
% Internal processing note.
% Internal processing note.

arguments
    wakeRaw struct
    fitSettings struct
end

start_m = fitSettings.start * unitScaleLength(fitSettings.unit);
end_m   = fitSettings.end   * unitScaleLength(fitSettings.unit);

if end_m <= start_m
    error('The wake fitting end point must be greater than the start point.');
end

if isfield(fitSettings, 'pointCount')
    pointCount = fitSettings.pointCount;
else
    error('Missing fitSettings.pointCount.');
end

if pointCount < 2
    error('Fit sample points must be at least 2.');
end

sMin = min(wakeRaw.s_m);
sMax = max(wakeRaw.s_m);

if start_m < sMin || end_m > sMax
    warning('The fitting range is outside the wake-file range. Extrapolation/interpolation will be used; please check the settings.');
end

% Internal processing note.
s_m = linspace(start_m, end_m, pointCount).';

% Internal processing note.
wp = interp1(wakeRaw.s_m, wakeRaw.value, s_m, 'linear', 'extrap');

t_s = s_m / 299792458;

fitData = struct();
fitData.s_m = s_m;
fitData.t_s = t_s;
fitData.wp = wp(:);

fitData.start_m = start_m;
fitData.end_m = end_m;
fitData.pointCount = pointCount;

if pointCount > 1
    fitData.step_m = mean(diff(s_m));
else
    fitData.step_m = NaN;
end
end