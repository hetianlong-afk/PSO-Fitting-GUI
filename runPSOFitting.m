function result = runPSOFitting(data, fitData, peakInfo, settings, progressCallback, stopCallback)
% Internal processing note.
%
% Internal processing note.
% Internal processing note.

if nargin < 5 || isempty(progressCallback)
    progressCallback = [];
end
if nargin < 6 || isempty(stopCallback)
    stopCallback = @() false;
end

useMask = logical(peakInfo.use(:));
fr_Hz = peakInfo.frequency_Hz(useMask);
if isempty(fr_Hz)
    error('No impedance peaks have been selected; PSO cannot run.');
end

nModes = numel(fr_Hz);

bounds = settings.bounds;
if istable(bounds)
    A_min = bounds.A_min(:);
    A_max = bounds.A_max(:);
    Q_min = bounds.Q_min(:);
    Q_max = bounds.Q_max(:);
else
    A_min = bounds(:,1); A_max = bounds(:,2); Q_min = bounds(:,3); Q_max = bounds(:,4);
end

% Internal processing note.
if numel(A_min) == numel(useMask)
    A_min = A_min(useMask); A_max = A_max(useMask);
    Q_min = Q_min(useMask); Q_max = Q_max(useMask);
end

if numel(A_min) ~= nModes
    error('The number of PSO bounds does not match the number of selected modes.');
end

lb = zeros(1, 2*nModes);
ub = zeros(1, 2*nModes);
lb(1:2:end) = A_min;
ub(1:2:end) = A_max;
lb(2:2:end) = Q_min;
ub(2:2:end) = Q_max;

objFun = @(x) wakeObjective(x, fr_Hz, fitData.t_s, fitData.wp, settings.direction);

outFun = @(optimValues,state) psoOutputFunction(optimValues, state, fr_Hz, fitData, settings, progressCallback, stopCallback);

options = optimoptions('particleswarm', ...
    'SwarmSize', settings.swarmSize, ...
    'MaxIterations', settings.maxIterations, ...
    'FunctionTolerance', settings.functionTolerance, ...
    'Display', settings.displayMode, ...
    'OutputFcn', outFun);

[xBest, fval, exitflag, output] = particleswarm(objFun, 2*nModes, lb, ub, options);

wakeFit = wakeFromParameters(xBest, fr_Hz, fitData.t_s, settings.direction);
normalizedError = sum((wakeFit(:)-fitData.wp(:)).^2) / max(sum(fitData.wp(:).^2), eps);

% Internal processing note.
cspeed = 299792458;
sigmaZ_m = settings.sigmaZ_m;
sigmaT_s = sigmaZ_m / cspeed;
tau_s = (-6*sigmaT_s):(0.001*sigmaT_s):(6*sigmaT_s);
if numel(tau_s) < 10
    tau_s = linspace(-300e-12, 300e-12, 6001);
end
norm_den_dist = 1/sqrt(2*pi)/sigmaT_s * exp(-0.5*(tau_s/sigmaT_s).^2);
F = calcFormFactor(tau_s, norm_den_dist, fr_Hz, 'scalar');

A = xBest(1:2:end).';
Q = xBest(2:2:end).';
RoverQ = A ./ F(:) ./ (2*pi*fr_Hz(:)) * settings.wakeChargeScale;

% Internal processing note.
% Internal processing note.
% Internal processing note.
RoverQForImpedance = RoverQ;

ZfitComplex = resonatorSum(data.impedanceRaw.f_Hz, fr_Hz, Q, RoverQForImpedance, settings.direction);
ZfitAbs = abs(ZfitComplex);

result = struct();
result.fr_Hz = fr_Hz(:);
result.A = A(:);
result.Q = Q(:);
result.RoverQ = RoverQ(:);
result.xBest = xBest(:);
result.fval = fval;
result.normalizedError = normalizedError;
result.wakeFit = wakeFit(:);
result.fit_s_m = fitData.s_m(:);
result.fit_t_s = fitData.t_s(:);
result.fit_wp = fitData.wp(:);
result.impedanceFitComplex = ZfitComplex(:);
result.impedanceFitAbs = ZfitAbs(:);
result.impedance_f_Hz = data.impedanceRaw.f_Hz(:);
result.selectedPeakInfo = subsetPeakInfo(peakInfo, useMask);
result.allPeakInfo = peakInfo;
result.settings = settings;
result.exitflag = exitflag;
result.output = output;
result.timestamp = datetime('now');
end

function stop = psoOutputFunction(optimValues, state, fr_Hz, fitData, settings, progressCallback, stopCallback)
stop = false;
try
    stop = logical(stopCallback());
catch
    stop = false;
end

if ~isempty(progressCallback)
    info = struct();
    info.state = state;
    info.iteration = getfieldSafe(optimValues, 'iteration', NaN);
    info.bestFval = getfieldSafe(optimValues, 'bestfval', NaN);
    bestx = getfieldSafe(optimValues, 'bestx', []);
    info.bestX = bestx;
    if ~isempty(bestx)
        info.currentWakeFit = wakeFromParameters(bestx, fr_Hz, fitData.t_s, settings.direction);
        info.normalizedError = sum((info.currentWakeFit(:)-fitData.wp(:)).^2) / max(sum(fitData.wp(:).^2), eps);
    else
        info.currentWakeFit = [];
        info.normalizedError = NaN;
    end
    try
        progressCallback(info);
    catch ME
        warning(ME.identifier,'PSO progress callback failed: %s', ME.message);
    end
end
end

function val = getfieldSafe(s, name, defaultVal)
if isstruct(s) && isfield(s, name)
    val = s.(name);
else
    val = defaultVal;
end
end

function sub = subsetPeakInfo(peakInfo, mask)
sub = peakInfo;
fields = fieldnames(peakInfo);
for k = 1:numel(fields)
    v = peakInfo.(fields{k});
    if isnumeric(v) || islogical(v) || isstring(v)
        if size(v,1) == numel(mask)
            sub.(fields{k}) = v(mask,:);
        end
    end
end
end
