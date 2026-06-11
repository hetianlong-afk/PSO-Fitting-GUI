function savePSOResults(result, data, settings, saveFolder, broadbandResult) %#ok<INUSD>
%SAVEPSORESULTS Save final Excel results only.
%
% Output files:
%   1. trapped_mode_parameters.xlsx
%   2. broadband_factors.xlsx, only if broadbandResult has been calculated
%
% Other intermediate files are not saved.

if nargin < 5
    broadbandResult = [];
end

if ~exist(saveFolder, 'dir')
    mkdir(saveFolder);
end

% ============================================================
% Clean old generated files.
% ============================================================
oldFiles = { ...
    'fit_parameters.csv', ...
    'config.mat', ...
    'result_summary.txt', ...
    'original_files.txt', ...
    'broadband_factors.mat', ...
    'impedance_fit.fig', ...
    'wake_fit.fig', ...
    'impedance_fit.png', ...
    'wake_fit.png', ...
    'trapped_mode_parameters.xlsx', ...
    'broadband_factors.xlsx'};

for k = 1:numel(oldFiles)
    f = fullfile(saveFolder, oldFiles{k});
    if isfile(f)
        try
            delete(f);
        catch
        end
    end
end

% ============================================================
% 1. Save trapped-mode parameters.
%    Format:
%       Frequency [unit], Q, R/Q [unit], Rs [unit]
% ============================================================
fr_Hz = result.fr_Hz(:);
Q = result.Q(:);
RoverQ = result.RoverQ(:);
Rs = RoverQ .* Q;

[freqScale, freqUnit] = chooseFrequencyDisplayUnitLocal(fr_Hz);

if strcmpi(settings.direction, 'transverse')
    baseImpUnit = 'Ω/m';
else
    baseImpUnit = 'Ω';
end

[rqScale, rqUnit] = chooseImpedanceDisplayUnitLocal(RoverQ, baseImpUnit);
[rsScale, rsUnit] = chooseImpedanceDisplayUnitLocal(Rs, baseImpUnit);

Frequency = fr_Hz ./ freqScale;
RoverQ_value = RoverQ ./ rqScale;
Rs_value = Rs ./ rsScale;

trapHeader = { ...
    sprintf('Frequency [%s]', freqUnit), ...
    'Q', ...
    sprintf('R/Q [%s]', rqUnit), ...
    sprintf('Rs [%s]', rsUnit)};

trapData = [ ...
    num2cell(Frequency), ...
    num2cell(Q), ...
    num2cell(RoverQ_value), ...
    num2cell(Rs_value)];

trapCell = [trapHeader; trapData];

trapFile = fullfile(saveFolder, 'trapped_mode_parameters.xlsx');
writecell(trapCell, trapFile, 'Sheet', 'TrappedModeParameters');
formatExcelTimesNewRomanLocal(trapFile);

% ============================================================
% 2. Save broadband factors, if calculated.
%    Longitudinal:
%       Sigma [mm], Loss factor [unit], Effective impedance [unit]
%    Transverse:
%       Sigma [mm], Kick factor [unit]
% ============================================================
if ~isempty(broadbandResult) && isstruct(broadbandResult) && ...
        isfield(broadbandResult, 'calculated') && broadbandResult.calculated

    sigmaZ_mm = broadbandResult.sigmaZ_mm(:);

    if strcmpi(broadbandResult.direction, 'longitudinal')
        [lossValues, lossUnit] = formatVpCVectorLocal( ...
            broadbandResult.lossFactor_VpC(:), 'V/pC');

        [zeffValues, zeffUnit] = formatOhmVectorLocal( ...
            broadbandResult.effectiveImpedance_Ohm(:));

        broadbandHeader = { ...
            'Sigma [mm]', ...
            sprintf('Loss factor [%s]', lossUnit), ...
            sprintf('Effective impedance [%s]', zeffUnit)};

        broadbandData = [ ...
            num2cell(sigmaZ_mm), ...
            lossValues(:), ...
            zeffValues(:)];

    elseif strcmpi(broadbandResult.direction, 'transverse')
        [kickValues, kickUnit] = formatVpCVectorLocal( ...
            broadbandResult.kickFactor_VpC_per_m(:), 'V/pC/m');

        broadbandHeader = { ...
            'Sigma [mm]', ...
            sprintf('Kick factor [%s]', kickUnit)};

        broadbandData = [ ...
            num2cell(sigmaZ_mm), ...
            kickValues(:)];
    else
        broadbandHeader = {};
        broadbandData = {};
    end

    if ~isempty(broadbandHeader)
        broadbandCell = [broadbandHeader; broadbandData];

        broadbandFile = fullfile(saveFolder, 'broadband_factors.xlsx');
        writecell(broadbandCell, broadbandFile, 'Sheet', 'BroadbandFactors');
        formatExcelTimesNewRomanLocal(broadbandFile);
    end
end
end

% ============================================================
% Local formatting helpers
% ============================================================

function [values, unitText] = formatVpCVectorLocal(valuesVpC, baseUnit)
% For loss factor and kick factor.
% Rule:
%   max(abs(value)) < 0.1 V/pC  -> mV/pC
%   otherwise                   -> V/pC
% Very small displayed values are written in scientific notation.

valuesVpC = valuesVpC(:);
finiteValues = valuesVpC(isfinite(valuesVpC));

if isempty(finiteValues)
    unitText = baseUnit;
    values = repmat({'NaN'}, numel(valuesVpC), 1);
    return;
end

maxAbs = max(abs(finiteValues));

if maxAbs < 0.1
    scale = 1e3;
    if strcmp(baseUnit, 'V/pC/m')
        unitText = 'mV/pC/m';
    else
        unitText = 'mV/pC';
    end
else
    scale = 1;
    unitText = baseUnit;
end

values = cell(numel(valuesVpC), 1);
for i = 1:numel(valuesVpC)
    values{i} = formatNumberTextLocal(valuesVpC(i) * scale);
end
end

function [values, unitText] = formatOhmVectorLocal(valuesOhm)
% For longitudinal effective impedance.
% Rule:
%   max(abs(value)) > 0.1 Ω, i.e. > 100 mΩ -> Ω
%   otherwise                              -> mΩ
% Very small displayed values are written in scientific notation.

valuesOhm = valuesOhm(:);
finiteValues = valuesOhm(isfinite(valuesOhm));

if isempty(finiteValues)
    unitText = 'Ω';
    values = repmat({'NaN'}, numel(valuesOhm), 1);
    return;
end

maxAbs = max(abs(finiteValues));

if maxAbs > 0.1
    scale = 1;
    unitText = 'Ω';
else
    scale = 1e3;
    unitText = 'mΩ';
end

values = cell(numel(valuesOhm), 1);
for i = 1:numel(valuesOhm)
    values{i} = formatNumberTextLocal(valuesOhm(i) * scale);
end
end

function txt = formatNumberTextLocal(x)
if ~isfinite(x)
    txt = 'NaN';
    return;
end

absX = abs(x);

if absX ~= 0 && absX < 0.01
    txt = sprintf('%.6e', x);
else
    txt = sprintf('%.6g', x);
end
end

function [scale, unitName] = chooseFrequencyDisplayUnitLocal(freq_Hz)
x = max(abs(freq_Hz(:)));

if isempty(x) || ~isfinite(x) || x <= 0
    scale = 1e9;
    unitName = 'GHz';
    return;
end

if x >= 1e9
    scale = 1e9;
    unitName = 'GHz';
elseif x >= 1e6
    scale = 1e6;
    unitName = 'MHz';
elseif x >= 1e3
    scale = 1e3;
    unitName = 'kHz';
else
    scale = 1;
    unitName = 'Hz';
end
end

function [scale, unitName] = chooseImpedanceDisplayUnitLocal(values, baseUnit)
x = max(abs(values(:)));

if isempty(x) || ~isfinite(x) || x <= 0
    scale = 1;
    unitName = baseUnit;
    return;
end

if x >= 1e6
    scale = 1e6;
    if strcmp(baseUnit, 'Ω/m')
        unitName = 'MΩ/m';
    else
        unitName = 'MΩ';
    end
elseif x >= 1e3
    scale = 1e3;
    if strcmp(baseUnit, 'Ω/m')
        unitName = 'kΩ/m';
    else
        unitName = 'kΩ';
    end
else
    scale = 1;
    unitName = baseUnit;
end
end

function formatExcelTimesNewRomanLocal(filename)
% Format Excel font. This works on Windows with Microsoft Excel installed.
% If ActiveX is unavailable, the file is still saved normally.

try
    excel = actxserver('Excel.Application');
    excel.Visible = false;

    wb = excel.Workbooks.Open(filename);
    ws = wb.Worksheets.Item(1);

    usedRange = ws.UsedRange;
    usedRange.Font.Name = 'Times New Roman';
    usedRange.Font.Size = 16;

    usedRange.HorizontalAlignment = -4108; % xlCenter
    usedRange.VerticalAlignment = -4108;   % xlCenter

    ws.Columns.AutoFit();
    ws.Rows.AutoFit();

    wb.Save();
    wb.Close(false);
    excel.Quit();
    delete(excel);
catch
    % Do nothing. The xlsx file has already been written.
end
end