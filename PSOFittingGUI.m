function PSOFittingGUI
% Internal processing note.
% Internal processing note.

rootDir = fileparts(mfilename('fullpath'));
addpath(rootDir);
addpath(fullfile(rootDir, 'core'));

app = struct();
app.rootDir = rootDir;
app.data = [];
app.fitData = [];
app.peakInfo = [];
app.result = [];
app.broadbandResult = [];
app.stopRequested = false;
app.forceRerun = false;
app.currentSaveFolder = '';
app.impedanceGeneratedFromWake = false;  % Internal processing note.
app.userPrefFile = fullfile(rootDir, 'core', 'PSOFittingGUI_userpref.mat');
app.userPref = loadUserPrefs();

% Internal processing note.
app.defaults = struct();
app.defaults.headerLines = 3;
app.defaults.wakeXUnit = 'mm';
app.defaults.impedanceFreqUnit = 'GHz';
app.defaults.wakeYUnit = 'V/pC';
app.defaults.impedanceYUnit = 'Ω';
app.defaults.impedanceComponent = 'Real';
app.defaults.direction = 'transverse';
app.defaults.offsetValue = 1000;
app.defaults.offsetUnit = 'mm';
app.defaults.resultSuffix = 'PSO_Fitting_Results';
app.defaults.autoSave = true;
app.defaults.fitStart = 0;
app.defaults.fitEnd = 100;
app.defaults.fitPointCount = 5000;
app.defaults.fitUnit = 'm';
app.defaults.wakeDisplayMode = 'Full Range';
app.defaults.impDisplayMode = 'Full Range';
app.defaults.minPeakHeight = 1000;
app.defaults.minPeakDistance = 100;
app.defaults.freqMin = 0;
app.defaults.freqMax = Inf;
app.defaults.freqLimitUnit = 'GHz';
app.defaults.deleteFirstN = 0;
app.defaults.maxPeaks = Inf;
app.defaults.Amin = 1e-5;
app.defaults.Amax = 1;  % Internal processing note.
app.defaults.Qmin = 10;
app.defaults.Qmax = 1e5;
app.defaults.swarmSize = 1000;
app.defaults.maxIterations = 1000;
app.defaults.functionTolerance = 1e-10;
app.defaults.sigmaZ = 50;
app.defaults.sigmaZUnit = 'mm';
app.defaults.convertWakePointCount = 10000;  % Internal processing note.
app.defaults.convertFreqPointCount = 10000;  % Internal processing note.
app.defaults.adaptivePeakCount = 5;  % Internal processing note.
app.defaults.adaptiveRefineFactor = 50;  % Internal processing note.
app.defaults.adaptiveHalfWidthBins = 14;  % Internal processing note.
app.defaults.adaptiveMaxFreqPointCount = 20000;  % Internal processing note.
app.defaults.wakeChargeScale = 1e12;
app.defaults.f0 = 625;  % Internal processing note.
app.defaults.f0Unit = 'kHz';

% Internal processing note.
app.baseFigPosition = [20 35 1364 770];   % Reduced default GUI width after shortening file boxes and right plots.

app.fig = uifigure( ...
    'Name','PSO Fitting GUI', ...
    'Position', app.baseFigPosition, ...
    'AutoResizeChildren','off');
app.fig.CloseRequestFcn = @(~,~) closeApp();

% Root panel is manually resized by resizeResponsiveLayout().  The main
% uigridlayout is placed inside this panel because GridLayout.Position is
% read-only when it is a direct child of the figure.
app.rootPanel = uipanel(app.fig, ...
    'BorderType', 'none', ...
    'Units', 'pixels', ...
    'Position', [1 1 app.baseFigPosition(3) app.baseFigPosition(4)], ...
    'AutoResizeChildren', 'on');

mainGrid = uigridlayout(app.rootPanel, [2 2]);
app.mainGrid = mainGrid;

mainGrid.RowHeight = {58, '1x'};
mainGrid.ColumnWidth = {844, 464};
mainGrid.Padding = [8 8 8 8];
mainGrid.RowSpacing = 4;
mainGrid.ColumnSpacing = 20;

% Internal processing note.
% ------------------------- Custom large tab-title bar -------------------------
app.tabButtonGrid = uigridlayout(mainGrid, [1 4]);
app.tabButtonGrid.Layout.Row = 1;
app.tabButtonGrid.Layout.Column = [1 2];
app.tabButtonGrid.ColumnWidth = {'1x','1.25x','1x','1x'};
app.tabButtonGrid.RowHeight = {'1x'};
app.tabButtonGrid.Padding = [0 0 0 0];
app.tabButtonGrid.ColumnSpacing = 4;

app.btnTabFiles = uibutton(app.tabButtonGrid, ...
    'Text', 'Files', ...
    'FontName', 'Times New Roman', ...
    'FontSize', 22, ...
    'FontWeight', 'bold', ...
    'ButtonPushedFcn', @(~,~) selectMainTab('Files'));
app.btnTabFiles.Layout.Row = 1;
app.btnTabFiles.Layout.Column = 1;

app.btnTabFit = uibutton(app.tabButtonGrid, ...
    'Text', 'PSO Fitting', ...
    'FontName', 'Times New Roman', ...
    'FontSize', 22, ...
    'FontWeight', 'bold', ...
    'ButtonPushedFcn', @(~,~) selectMainTab('PSO Fitting'));
app.btnTabFit.Layout.Row = 1;
app.btnTabFit.Layout.Column = 2;

app.btnTabResults = uibutton(app.tabButtonGrid, ...
    'Text', 'Results', ...
    'FontName', 'Times New Roman', ...
    'FontSize', 22, ...
    'FontWeight', 'bold', ...
    'ButtonPushedFcn', @(~,~) selectMainTab('Results'));
app.btnTabResults.Layout.Row = 1;
app.btnTabResults.Layout.Column = 3;

app.lblTabSpacer = uilabel(app.tabButtonGrid, 'Text', '');
app.lblTabSpacer.Layout.Row = 1;
app.lblTabSpacer.Layout.Column = 4;

% ------------------------- Left page content area -------------------------
app.pageStack = uigridlayout(mainGrid, [1 1]);
app.pageStack.Layout.Row = 2;
app.pageStack.Layout.Column = 1;
app.pageStack.RowHeight = {'1x'};
app.pageStack.ColumnWidth = {'1x'};
app.pageStack.Padding = [0 0 0 0];
app.pageStack.RowSpacing = 0;
app.pageStack.ColumnSpacing = 0;

% ------------------------- Right plot area -------------------------
plotGrid = uigridlayout(mainGrid, [3 1]);
plotGrid.Layout.Row = 2;
plotGrid.Layout.Column = 2;
plotGrid.RowHeight = {330,330,'1x'};   % v9: enlarge wake/impedance plots while keeping them on the right.
plotGrid.ColumnWidth = {'1x'};
plotGrid.Padding = [0 0 0 0];
plotGrid.RowSpacing = 8;
plotGrid.ColumnSpacing = 0;

% Internal processing note.
app.axWake = uiaxes(plotGrid);
app.axWake.Layout.Row = 1;
app.axWake.Layout.Column = 1;
title(app.axWake, '');
xlabel(app.axWake, 'Position / m');
ylabel(app.axWake, 'Wake Potential');
grid(app.axWake, 'on');

% Internal processing note.
app.axImp = uiaxes(plotGrid);
app.axImp.Layout.Row = 2;
app.axImp.Layout.Column = 1;
title(app.axImp, '');
xlabel(app.axImp, 'Frequency / GHz');
ylabel(app.axImp, 'Impedance');
grid(app.axImp, 'on');

app.currentPage = 'Files';

createFileTab();
createFitTab();
createResultTab();

selectMainTab('Files');

applyUIFont16(app.fig);

% applyUIFont16 sets normal controls to 20 pt, so reset the custom tab buttons to 22 pt here.
updateTabButtonStyle();
if isfield(app, 'tblPeaks') && isvalid(app.tblPeaks)
    app.tblPeaks.FontSize = 21;
end

updateDisplayControls();
updateStatus('Select a wake file. Browse an impedance file or generate it from the wake potential.');
% Responsive resizing: keep the designed proportions when the window is resized or maximized.
app.fig.SizeChangedFcn = @(~,~) resizeResponsiveLayout();
resizeResponsiveLayout();
% ========================= Responsive layout helper =========================
    function resizeResponsiveLayout()
        % Scale the fixed-width GUI design when the main window is resized.
        % The base size corresponds to the default window below.
        try
            pos = app.fig.Position;

            % Manually resize root panel because figure AutoResizeChildren is off.
            if isfield(app, 'rootPanel') && isvalid(app.rootPanel)
                app.rootPanel.Position = [1 1 max(1,pos(3)-2) max(1,pos(4)-2)];
            end

            baseW = app.baseFigPosition(3);
            baseH = app.baseFigPosition(4);
            sx = max(0.75, pos(3) / baseW);
            sy = max(0.75, pos(4) / baseH);
            sf = min(sx, sy);
            sf = max(0.85, min(1.60, sf));

            % Main two-column layout.  The right plot width is slightly reduced
            % compared with v12 so the default GUI is not overly wide.
            mainGrid.RowHeight = {round(58*sy), '1x'};
            mainGrid.ColumnWidth = {round(844*sx), round(464*sx)};
            mainGrid.ColumnSpacing = max(1, round(20*sx));
            mainGrid.Padding = round([8 8 8 8] .* [sx sy sx sy]);

            plotGrid.RowHeight = {round(330*sy), round(330*sy), '1x'};
            plotGrid.RowSpacing = max(4, round(8*sy));

            % Files page layout.
            if isfield(app,'fileGrid') && isvalid(app.fileGrid)
                app.fileGrid.RowHeight = scaleCell({44,44,44,44,48,44,44,34,44,30,3,50}, sy);
                app.fileGrid.Padding = round([12 8 12 6] .* [sx sy sx sy]);
                app.fileGrid.RowSpacing = max(2, round(4*sy));
            end
            setColumnWidth('fileRow1', {155,660,'1x'}, sx);
            setColumnWidth('fileRow2', {122,60,80,18,135,150,'1x',1,1,1}, sx);
            setColumnWidth('fileRow3', {155,60,80,18,165,70,'1x',1,1,1}, sx);
            setColumnWidth('fileRow4', {145,10,90,6,86,30,95,6,95,'1x',1,1}, sx);
            setColumnWidth('fileRow5', {145,10,90,6,86,30,95,6,95,24,105,4,120,'1x',1,1}, sx);
            setColumnWidth('fileRow6', {185,6,26,6,205,272,'1x',1,1,1}, sx);
            setColumnWidth('fileRow7', {815,'1x',1}, sx);
            setColumnWidth('fileRow8', {700,'1x',1}, sx);
            setColumnWidth('fileRow9', {155,140,220,20,'1x',1,1,1,1,1}, sx);
            setColumnWidth('fileRow10', {700,'1x',1}, sx);
            setColumnWidth('fileRow11', {700,'1x',1}, sx);
            setColumnWidth('fileRow12', {700,'1x',1}, sx);

            % Fit/PSO page layout.
            if isfield(app,'fitGrid') && isvalid(app.fitGrid)
                app.fitGrid.RowHeight = scaleCell({44,44,44,44,44,44,44,300,'1x'}, sy);
                app.fitGrid.Padding = round([12 8 12 6] .* [sx sy sx sy]);
                app.fitGrid.RowSpacing = max(2, round(5*sy));
            end
            setColumnWidth('fitRow1', {90,90,28,86,90,28,160,105,85,40,'1x',1}, sx);
            setColumnWidth('fitRow2', {145,105,28,145,105,28,95,'1x',1,1}, sx);
            setColumnWidth('fitRow3', {210,105,35,245,105,'1x',1,1}, sx);
            setColumnWidth('fitRow4', {200,235,'1x',1,1,1}, sx);
            setColumnWidth('fitRow5', {70,105,70,105,70,105,70,105,'1x',1,1,1}, sx);
            setColumnWidth('fitRow6', {110,105,140,105,95,105,'1x',1,1,1}, sx);
            setColumnWidth('fitRow7', {210,140,26,420,'1x',1,1}, sx);
            setColumnWidth('fitRow8', {820,'1x'}, sx);

            % Results page layout.
            if isfield(app,'resultGrid') && isvalid(app.resultGrid)
                app.resultGrid.RowHeight = scaleCell({38,60,180,'1x'}, sy);
                app.resultGrid.Padding = round([12 8 12 6] .* [sx sy sx sy]);
                app.resultGrid.RowSpacing = max(2, round(6*sy));
            end
            setColumnWidth('resultRow1', {160,190,190,'1x',1,1,1,1}, sx);
            setColumnWidth('resultRow3', {820,'1x'}, sx);

            % Font sizes.
            applyScaledFonts(sf);
        catch ME
            warning(ME.identifier, 'Responsive layout update failed: %s', ME.message);
        end
    end

    function c = scaleCell(baseCell, s)
        c = baseCell;
        for ii = 1:numel(c)
            if isnumeric(c{ii})
                c{ii} = max(1, round(c{ii} * s));
            end
        end
    end

    function setColumnWidth(fieldName, baseCell, s)
        try
            if isfield(app, fieldName) && isvalid(app.(fieldName))
                app.(fieldName).ColumnWidth = scaleCell(baseCell, s);
            end
        catch
        end
    end

    function applyScaledFonts(sf)
        normalFont = max(12, round(20*sf));
        tabFont = max(14, round(22*sf));
        axisFont = max(10, round(16*sf));
        peakTableFont = max(12, round(21*sf));

        objs = findall(app.fig);
        for kk = 1:numel(objs)
            obj = objs(kk);
            try
                if isprop(obj, 'FontName')
                    obj.FontName = 'Times New Roman';
                end
            catch
            end
            try
                if isprop(obj, 'FontSize')
                    obj.FontSize = normalFont;
                end
            catch
            end
        end

        try
            app.btnTabFiles.FontSize = tabFont;
            app.btnTabFit.FontSize = tabFont;
            app.btnTabResults.FontSize = tabFont;
        catch
        end
        try
            if isfield(app,'tblPeaks') && isvalid(app.tblPeaks)
                app.tblPeaks.FontSize = peakTableFont;
            end
            if isfield(app,'tblResults') && isvalid(app.tblResults)
                app.tblResults.FontSize = normalFont;
            end
        catch
        end
        try
            setAxisScaledFont(app.axWake, axisFont);
            setAxisScaledFont(app.axImp, axisFont);
        catch
        end
    end

    function setAxisScaledFont(ax, fs)
        if isempty(ax) || ~isvalid(ax)
            return;
        end
        ax.FontName = 'Times New Roman';
        ax.FontSize = fs;
        ax.XLabel.FontName = 'Times New Roman';
        ax.XLabel.FontSize = fs;
        ax.YLabel.FontName = 'Times New Roman';
        ax.YLabel.FontSize = fs;
        ax.Title.FontName = 'Times New Roman';
        ax.Title.FontSize = fs;
        if ~isempty(ax.Legend) && isvalid(ax.Legend)
            ax.Legend.FontName = 'Times New Roman';
            ax.Legend.FontSize = fs;
        end
    end

% Internal processing note.
    function createFileTab()
        app.pageFiles = uipanel(app.pageStack, 'BorderType', 'none');
        app.pageFiles.Layout.Row = 1;
        app.pageFiles.Layout.Column = 1;
        tab = app.pageFiles;

        % Files page.  The row widths are intentionally fixed so that the
        % controls line up with the file-path edit boxes and with each other.
        g = uigridlayout(tab, [12 1]);
        g.RowHeight = {44,44,44,44,48,44,44,34,44,30,3,50};
        g.ColumnWidth = {'1x'};
        g.Padding = [12 8 12 6];
        g.RowSpacing = 4;
        g.ColumnSpacing = 0;
        app.fileGrid = g;

        commonRightWidth = 700;  % right edge shared by the file boxes and long labels

        % ===================== Row 1: wake file browse =====================
        row1 = uigridlayout(g, [1 3]);
        row1.Layout.Row = 1;
        row1.Layout.Column = 1;
        row1.RowHeight = {'1x'};
        row1.ColumnWidth = {155,660,'1x'};
        row1.Padding = [0 0 0 0];
        row1.ColumnSpacing = 2;
        app.fileRow1 = row1;

        app.btnBrowseWake = uibutton(row1, ...
            'Text', 'File Browse', ...
            'FontWeight', 'bold', ...
            'ButtonPushedFcn', @browseWake);
        app.btnBrowseWake.Layout.Row = 1;
        app.btnBrowseWake.Layout.Column = 1;

        app.edWakeFile = uieditfield(row1, 'text');
        app.edWakeFile.Layout.Row = 1;
        app.edWakeFile.Layout.Column = 2;
        decorateFileBox(app.edWakeFile);

        % ===================== Row 2: bunch length and fitting direction =====================
        row2 = uigridlayout(g, [1 10]);
        row2.Layout.Row = 2;
        row2.Layout.Column = 1;
        row2.RowHeight = {'1x'};
        row2.ColumnWidth = {122,68,82,40,135,170,'1x',1,1,1};
        row2.Padding = [0 0 0 0];
        row2.ColumnSpacing = 2;
        app.fileRow2 = row2;

        lbl = uilabel(row2, 'Text', 'Bunch Length');
        lbl.Layout.Row = 1;
        lbl.Layout.Column = 1;

        app.edSigmaZ = uieditfield(row2,'text', ...
            'Value', num2str(app.defaults.sigmaZ), ...
            'ValueChangedFcn', @mainSettingsChanged);
        app.edSigmaZ.Layout.Row = 1;
        app.edSigmaZ.Layout.Column = 2;

        app.ddSigmaZUnit = uidropdown(row2, ...
            'Items', {'mm','cm','m'}, ...
            'Value', app.defaults.sigmaZUnit, ...
            'ValueChangedFcn', @mainSettingsChanged);
        app.ddSigmaZUnit.Layout.Row = 1;
        app.ddSigmaZUnit.Layout.Column = 3;

        lbl = uilabel(row2, 'Text', 'Fitting Direction');
        lbl.Layout.Row = 1;
        lbl.Layout.Column = 5;

        app.ddDirection = uidropdown(row2, ...
            'Items', {'Transverse','Longitudinal'}, ...
            'Value', 'Transverse', ...
            'ValueChangedFcn', @directionChanged);
        app.ddDirection.Layout.Row = 1;
        app.ddDirection.Layout.Column = 6;

        % ===================== Row 3: transverse offset and header lines =====================
        row3 = uigridlayout(g, [1 10]);
        row3.Layout.Row = 3;
        row3.Layout.Column = 1;
        row3.RowHeight = {'1x'};
        row3.ColumnWidth = {155,68,82,40,165,70,'1x',1,1,1};
        row3.Padding = [0 0 0 0];
        row3.ColumnSpacing = 2;
        app.fileRow3 = row3;

        lbl = uilabel(row3, 'Text', 'Transverse Offset');
        lbl.Layout.Row = 1;
        lbl.Layout.Column = 1;

        app.edOffset = uieditfield(row3, 'text', ...
            'Value', num2str(app.defaults.offsetValue), ...
            'ValueChangedFcn', @mainSettingsChanged);
        app.edOffset.Layout.Row = 1;
        app.edOffset.Layout.Column = 2;

        app.ddOffsetUnit = uidropdown(row3, ...
            'Items', {'m','cm','mm'}, ...
            'Value', app.defaults.offsetUnit, ...
            'ValueChangedFcn', @mainSettingsChanged);
        app.ddOffsetUnit.Layout.Row = 1;
        app.ddOffsetUnit.Layout.Column = 3;

        lbl = uilabel(row3, 'Text', 'Skip First N Lines');
        lbl.Layout.Row = 1;
        lbl.Layout.Column = 5;

        app.edHeaderLines = uieditfield(row3, 'text', ...
            'Value', num2str(app.defaults.headerLines));
        app.edHeaderLines.Layout.Row = 1;
        app.edHeaderLines.Layout.Column = 6;

        app.lblOffsetHint = uilabel(row3, 'Text', '', 'Visible', 'off');
        app.lblOffsetHint.Layout.Row = 1;
        app.lblOffsetHint.Layout.Column = 8;

        % ===================== Row 4: wake units =====================
        row4 = uigridlayout(g, [1 12]);
        row4.Layout.Row = 4;
        row4.Layout.Column = 1;
        row4.RowHeight = {'1x'};
        row4.ColumnWidth = {150,20,105,6,86,50,112,6,100,'1x',1,1};
        row4.Padding = [0 0 0 0];
        row4.ColumnSpacing = 0;
        app.fileRow4 = row4;

        lbl = uilabel(row4, 'Text', 'Wake Units', 'FontWeight', 'bold');
        lbl.Layout.Row = 1;
        lbl.Layout.Column = 1;

        lbl = uilabel(row4, 'Text', 'Wake s');
        lbl.Layout.Row = 1;
        lbl.Layout.Column = 3;

        app.ddWakeFileUnit = uidropdown(row4, ...
            'Items', {'mm','m'}, ...
            'Value', app.defaults.wakeXUnit);
        app.ddWakeFileUnit.Layout.Row = 1;
        app.ddWakeFileUnit.Layout.Column = 5;

        lbl = uilabel(row4, 'Text', 'Wake Wp');
        lbl.Layout.Row = 1;
        lbl.Layout.Column = 7;

        app.ddWakeYFileUnit = uidropdown(row4, ...
            'Items', {'V/pC','V/C'}, ...
            'Value', app.defaults.wakeYUnit);
        app.ddWakeYFileUnit.Layout.Row = 1;
        app.ddWakeYFileUnit.Layout.Column = 9;

        % ===================== Row 5: impedance units, aligned with Row 4 =====================
        row5 = uigridlayout(g, [1 16]);
        row5.Layout.Row = 5;
        row5.Layout.Column = 1;
        row5.RowHeight = {'1x'};
        row5.ColumnWidth = {150,20,105,6,86,50,112,6,100,43,115,3,120,'1x',1,1};
        row5.Padding = [0 0 0 0];
        row5.ColumnSpacing = 0;
        app.fileRow5 = row5;

        lbl = uilabel(row5, 'Text', 'Impedance Units', 'FontWeight', 'bold');
        try, lbl.WordWrap = 'on'; catch, end
        lbl.Layout.Row = 1;
        lbl.Layout.Column = 1;

        lbl = uilabel(row5, 'Text', sprintf('Impedance\nFrequency'));
        try, lbl.WordWrap = 'on'; catch, end
        lbl.Layout.Row = 1;
        lbl.Layout.Column = 3;

        app.ddImpFileUnit = uidropdown(row5, ...
            'Items', {'GHz','MHz','kHz','Hz'}, ...
            'Value', app.defaults.impedanceFreqUnit);
        app.ddImpFileUnit.Layout.Row = 1;
        app.ddImpFileUnit.Layout.Column = 5;

        lbl = uilabel(row5, 'Text', sprintf('Impedance\nValue'));
        try, lbl.WordWrap = 'on'; catch, end
        lbl.Layout.Row = 1;
        lbl.Layout.Column = 7;

        app.ddImpYFileUnit = uidropdown(row5, ...
            'Items', {'Ω','mΩ','kΩ','MΩ'}, ...
            'Value', app.defaults.impedanceYUnit);
        app.ddImpYFileUnit.Layout.Row = 1;
        app.ddImpYFileUnit.Layout.Column = 9;

        lbl = uilabel(row5, 'Text', sprintf('Impedance\nComponent'));
        try, lbl.WordWrap = 'on'; catch, end
        lbl.Layout.Row = 1;
        lbl.Layout.Column = 11;

        app.ddImpComponent = uidropdown(row5, ...
            'Items', {'Real','Magnitude'}, ...
            'ItemsData', {'Real','Abs'}, ...
            'Value', app.defaults.impedanceComponent);
        app.ddImpComponent.Layout.Row = 1;
        app.ddImpComponent.Layout.Column = 13;

        % ===================== Row 6: impedance source buttons =====================
        row6 = uigridlayout(g, [1 10]);
        row6.Layout.Row = 6;
        row6.Layout.Column = 1;
        row6.RowHeight = {'1x'};
        
        % Columns:
        % 1 Impedance Browse
        % 2 small gap
        % 3 or
        % 4 small gap
        % 5 Wake to Impedance
        % 6 filler to keep total right edge
        row6.ColumnWidth = {185,6,26,6,205,272,'1x',1,1,1};
        row6.Padding = [0 0 0 0];
        row6.ColumnSpacing = 0;
        app.fileRow6 = row6;
        
        app.btnBrowseImp = uibutton(row6, ...
            'Text', 'Impedance Browse', ...
            'FontWeight', 'bold', ...
            'ButtonPushedFcn', @chooseBrowseImpedanceMode);
        app.btnBrowseImp.Layout.Row = 1;
        app.btnBrowseImp.Layout.Column = 1;
        
        lbl = uilabel(row6, ...
            'Text', 'or', ...
            'HorizontalAlignment', 'center');
        lbl.Layout.Row = 1;
        lbl.Layout.Column = 3;
        
        app.btnWakeToImp = uibutton(row6, ...
            'Text', 'Wake to Impedance', ...
            'ButtonPushedFcn', @chooseWakeToImpedanceMode);
        app.btnWakeToImp.Layout.Row = 1;
        app.btnWakeToImp.Layout.Column = 5;
        
        app.ddImpSource = uidropdown(row6, ...
            'Items', {'Browse','Wake-to-Impedance'}, ...
            'Value', 'Browse', ...
            'ValueChangedFcn', @impedanceSourceChanged, ...
            'Visible', 'off');
        app.ddImpSource.Layout.Row = 1;
        app.ddImpSource.Layout.Column = 10;

        % ===================== Row 7: impedance file path =====================
        row7 = uigridlayout(g, [1 3]);
        row7.Layout.Row = 7;
        row7.Layout.Column = 1;
        row7.RowHeight = {'1x'};
        row7.ColumnWidth = {815,'1x',1};
        row7.Padding = [0 0 0 0];
        row7.ColumnSpacing = 0;
        app.fileRow7 = row7;

        app.edImpFile = uieditfield(row7, 'text');
        app.edImpFile.Layout.Row = 1;
        app.edImpFile.Layout.Column = 1;
        decorateFileBox(app.edImpFile);

        % ===================== Row 8: text/status line =====================
        row8 = uigridlayout(g, [1 3]);
        row8.Layout.Row = 8;
        row8.Layout.Column = 1;
        row8.RowHeight = {'1x'};
        row8.ColumnWidth = {commonRightWidth,'1x',1};
        row8.Padding = [0 0 0 0];
        row8.ColumnSpacing = 0;
        app.fileRow8 = row8;

        app.lblStatus = uilabel(row8, 'Text', '', 'FontColor', [0 0.25 0.6]);
        app.lblStatus.Layout.Row = 1;
        app.lblStatus.Layout.Column = 1;

        % ===================== Row 9: data loading and result controls =====================
        row9 = uigridlayout(g, [1 10]);
        row9.Layout.Row = 9;
        row9.Layout.Column = 1;
        row9.RowHeight = {'1x'};
        row9.ColumnWidth = {155,140,220,26,'1x',1,1,1,1,1};
        row9.Padding = [0 0 0 0];
        row9.ColumnSpacing = 5;
        app.fileRow9 = row9;

        app.btnRead = uibutton(row9, ...
            'Text', 'Load Data', ...
            'FontWeight', 'bold', ...
            'BackgroundColor', [0.92 0.92 0.92], ...
            'FontColor', [0 0.20 0.75], ...
            'ButtonPushedFcn', @readData);
        app.btnRead.Layout.Row = 1;
        app.btnRead.Layout.Column = 1;

        app.btnForceRerun = uibutton(row9, 'Text', 'Force Rerun', 'ButtonPushedFcn', @forceRerun);
        app.btnForceRerun.Layout.Row = 1;
        app.btnForceRerun.Layout.Column = 2;

        app.btnOpenFolder = uibutton(row9, 'Text', 'Open Result Folder', 'ButtonPushedFcn', @openResultFolder);
        app.btnOpenFolder.Layout.Row = 1;
        app.btnOpenFolder.Layout.Column = 3;

        app.edSuffix = uieditfield(row9, 'text', 'Value', app.defaults.resultSuffix, 'Visible', 'off');
        app.edSuffix.Layout.Row = 1;
        app.edSuffix.Layout.Column = 9;

        app.cbAutoSave = uicheckbox(row9, 'Text', 'Auto Save', 'Value', true, 'Visible', 'off');
        app.cbAutoSave.Layout.Row = 1;
        app.cbAutoSave.Layout.Column = 10;

        % ===================== Row 10: result path directly below Row 9 =====================
        row10 = uigridlayout(g, [1 3]);
        row10.Layout.Row = 10;
        row10.Layout.Column = 1;
        row10.RowHeight = {'1x'};
        row10.ColumnWidth = {commonRightWidth,'1x',1};
        row10.Padding = [0 0 0 0];
        row10.ColumnSpacing = 0;
        app.fileRow10 = row10;

        app.lblResultPath = uilabel(row10, ...
            'Text', 'Result path: not generated', ...
            'FontColor', [0.2 0.2 0.2]);
        app.lblResultPath.Layout.Row = 1;
        app.lblResultPath.Layout.Column = 1;

        % ===================== Row 11: separator line under result path =====================
        row11 = uigridlayout(g, [1 3]);
        row11.Layout.Row = 11;
        row11.Layout.Column = 1;
        row11.RowHeight = {'1x'};
        row11.ColumnWidth = {commonRightWidth,'1x',1};
        row11.Padding = [0 0 0 0];
        row11.ColumnSpacing = 0;
        app.fileRow11 = row11;

        sep = uipanel(row11, 'BorderType', 'none', 'BackgroundColor', [0.70 0.70 0.70]);
        sep.Layout.Row = 1;
        sep.Layout.Column = 1;

        % ===================== Row 12: batch-processing development note =====================
        row12 = uigridlayout(g, [1 3]);
        row12.Layout.Row = 12;
        row12.Layout.Column = 1;
        row12.RowHeight = {'1x'};
        row12.ColumnWidth = {commonRightWidth,'1x',1};
        row12.Padding = [0 0 0 0];
        row12.ColumnSpacing = 0;
        app.fileRow12 = row12;

        app.lblBatchNote = uilabel(row12, ...
            'Text', sprintf(['Batch file-processing functions are under active development\\n', ...
                             'and will be integrated into the GUI in a future version.']), ...
            'FontColor', [0.35 0.35 0.35]);
        app.lblBatchNote.Layout.Row = 1;
        app.lblBatchNote.Layout.Column = 1;
        try
            app.lblBatchNote.WordWrap = 'on';
        catch
        end
    end


    function createFitTab()
        app.pageFit = uipanel(app.pageStack, 'BorderType', 'none');
        app.pageFit.Layout.Row = 1;
        app.pageFit.Layout.Column = 1;
        tab = app.pageFit;

        main = uigridlayout(tab, [9 1]);
        main.RowHeight = {44,44,44,44,44,44,44,300,'1x'};
        main.ColumnWidth = {'1x'};
        main.Padding = [12 8 12 6];
        main.RowSpacing = 5;
        main.ColumnSpacing = 0;

        commonControlWidth = 820;

        % ---------- Row 1: fit range ----------
        row1 = uigridlayout(main, [1 12]);
        row1.Layout.Row = 1;
        row1.ColumnWidth = {90,90,28,86,90,28,160,105,85,40,'1x',1};
        row1.RowHeight = {'1x'};
        row1.Padding = [0 0 0 0];
        row1.ColumnSpacing = 4;
        app.fitRow1 = row1;

        placeLabel(row1, 'Fit Start', 1, 1);
        app.edFitStart = uieditfield(row1,'text', 'Value', num2str(app.defaults.fitStart));
        app.edFitStart.Layout.Row = 1;
        app.edFitStart.Layout.Column = 2;

        placeLabel(row1, 'Fit End', 1, 4);
        app.edFitEnd = uieditfield(row1,'text', 'Value', num2str(app.defaults.fitEnd));
        app.edFitEnd.Layout.Row = 1;
        app.edFitEnd.Layout.Column = 5;

        placeLabel(row1, 'Fit Sample Points', 1, 7);
        app.edFitPointCount = uieditfield(row1,'text', 'Value', num2str(app.defaults.fitPointCount));
        app.edFitPointCount.Layout.Row = 1;
        app.edFitPointCount.Layout.Column = 8;

        app.ddFitUnit = uidropdown(row1, 'Items', {'m','cm','mm'}, 'Value', app.defaults.fitUnit);
        app.ddFitUnit.Layout.Row = 1;
        app.ddFitUnit.Layout.Column = 9;

        % ---------- Row 2: frequency range ----------
        row2 = uigridlayout(main, [1 10]);
        row2.Layout.Row = 2;
        row2.ColumnWidth = {145,105,28,145,105,28,95,'1x',1,1};
        row2.RowHeight = {'1x'};
        row2.Padding = [0 0 0 0];
        row2.ColumnSpacing = 4;
        app.fitRow2 = row2;

        placeLabel(row2, 'Frequency Min', 1, 1);
        app.edPeakFreqMin = uieditfield(row2,'text', 'Value', num2str(app.defaults.freqMin));
        app.edPeakFreqMin.Layout.Row = 1;
        app.edPeakFreqMin.Layout.Column = 2;

        placeLabel(row2, 'Frequency Max', 1, 4);
        app.edPeakFreqMax = uieditfield(row2,'text', 'Value', 'Inf');
        app.edPeakFreqMax.Layout.Row = 1;
        app.edPeakFreqMax.Layout.Column = 5;

        app.ddPeakFreqUnit = uidropdown(row2, 'Items', {'GHz','MHz','kHz','Hz'}, 'Value', app.defaults.freqLimitUnit);
        app.ddPeakFreqUnit.Layout.Row = 1;
        app.ddPeakFreqUnit.Layout.Column = 7;

        % ---------- Row 3: peak detection settings ----------
        row3 = uigridlayout(main, [1 8]);
        row3.Layout.Row = 3;
        row3.ColumnWidth = {210,105,35,245,105,'1x',1,1};
        row3.RowHeight = {'1x'};
        row3.Padding = [0 0 0 0];
        row3.ColumnSpacing = 4;
        app.fitRow3 = row3;

        placeLabel(row3, 'Peak Height Threshold', 1, 1);
        app.edMinPeakHeight = uieditfield(row3,'text', 'Value', num2str(app.defaults.minPeakHeight));
        app.edMinPeakHeight.Layout.Row = 1;
        app.edMinPeakHeight.Layout.Column = 2;

        placeLabel(row3, 'Minimum Peak Distance', 1, 4);
        app.edMinPeakDistance = uieditfield(row3,'text', 'Value', num2str(app.defaults.minPeakDistance));
        app.edMinPeakDistance.Layout.Row = 1;
        app.edMinPeakDistance.Layout.Column = 5;

        % ---------- Row 4: apply / detect ----------
        row4 = uigridlayout(main, [1 6]);
        row4.Layout.Row = 4;
        row4.ColumnWidth = {200,235,'1x',1,1,1};
        row4.RowHeight = {'1x'};
        row4.Padding = [0 0 0 0];
        row4.ColumnSpacing = 6;
        app.fitRow4 = row4;

        app.btnApplyFitRange = uibutton(row4, 'Text', 'Apply Fit Range', 'FontWeight', 'bold', ...
            'ButtonPushedFcn', @applyFitRange);
        app.btnApplyFitRange.Layout.Row = 1;
        app.btnApplyFitRange.Layout.Column = 1;

        app.btnDetectPeaks = uibutton(row4, 'Text', 'Detect Impedance Peaks', 'FontWeight', 'bold', ...
            'ButtonPushedFcn', @detectPeaks);
        app.btnDetectPeaks.Layout.Row = 1;
        app.btnDetectPeaks.Layout.Column = 2;

        % ---------- Row 5: A/Q bounds; the detailed bounds table is hidden and handled in the background ----------
        row5 = uigridlayout(main, [1 12]);
        row5.Layout.Row = 5;
        row5.ColumnWidth = {70,105,70,105,70,105,70,105,'1x',1,1,1};
        row5.RowHeight = {'1x'};
        row5.Padding = [0 0 0 0];
        row5.ColumnSpacing = 4;
        app.fitRow5 = row5;

        placeLabel(row5, 'A Min', 1, 1);
        app.edAmin = uieditfield(row5,'text', 'Value', num2str(app.defaults.Amin));
        app.edAmin.Layout.Row = 1;
        app.edAmin.Layout.Column = 2;

        placeLabel(row5, 'A Max', 1, 3);
        app.edAmax = uieditfield(row5,'text', 'Value', num2str(app.defaults.Amax));
        app.edAmax.Layout.Row = 1;
        app.edAmax.Layout.Column = 4;

        placeLabel(row5, 'Q Min', 1, 5);
        app.edQmin = uieditfield(row5,'text', 'Value', num2str(app.defaults.Qmin));
        app.edQmin.Layout.Row = 1;
        app.edQmin.Layout.Column = 6;

        placeLabel(row5, 'Q Max', 1, 7);
        app.edQmax = uieditfield(row5,'text', 'Value', num2str(app.defaults.Qmax));
        app.edQmax.Layout.Row = 1;
        app.edQmax.Layout.Column = 8;

        app.tblBounds = uitable(row5, ...
            'ColumnName', {'Mode','Frequency [GHz]','A min','A max','Q min','Q max'}, ...
            'ColumnEditable', [false false true true true true], ...
            'Visible', 'off');
        app.tblBounds.Layout.Row = 1;
        app.tblBounds.Layout.Column = 12;

        % ---------- Row 6: PSO parameters ----------
        row6 = uigridlayout(main, [1 10]);
        row6.Layout.Row = 6;
        row6.ColumnWidth = {110,105,140,105,95,105,'1x',1,1,1};
        row6.RowHeight = {'1x'};
        row6.Padding = [0 0 0 0];
        row6.ColumnSpacing = 4;
        app.fitRow6 = row6;

        placeLabel(row6, 'Swarm Size', 1, 1);
        app.edSwarmSize = uieditfield(row6,'text', 'Value', num2str(app.defaults.swarmSize));
        app.edSwarmSize.Layout.Row = 1;
        app.edSwarmSize.Layout.Column = 2;

        placeLabel(row6, 'Max Iterations', 1, 3);
        app.edMaxIter = uieditfield(row6,'text', 'Value', num2str(app.defaults.maxIterations));
        app.edMaxIter.Layout.Row = 1;
        app.edMaxIter.Layout.Column = 4;

        placeLabel(row6, 'Tolerance', 1, 5);
        app.edTol = uieditfield(row6,'text', 'Value', num2str(app.defaults.functionTolerance));
        app.edTol.Layout.Row = 1;
        app.edTol.Layout.Column = 6;

        % ---------- Row 7: run / stop / progress ----------
        row7 = uigridlayout(main, [1 7]);
        row7.Layout.Row = 7;
        row7.ColumnWidth = {210,140,26,420,'1x',1,1};
        row7.RowHeight = {'1x'};
        row7.Padding = [0 0 0 0];
        row7.ColumnSpacing = 6;
        app.fitRow7 = row7;

        app.btnRun = uibutton(row7, 'Text', 'Run PSO Fitting', 'FontWeight', 'bold', ...
            'ButtonPushedFcn', @runPSO);
        app.btnRun.Layout.Row = 1;
        app.btnRun.Layout.Column = 1;

        app.btnStop = uibutton(row7, 'Text', 'Force Stop', 'ButtonPushedFcn', @stopPSO);
        app.btnStop.Layout.Row = 1;
        app.btnStop.Layout.Column = 2;

        app.lblProgress = uilabel(row7, 'Text', 'Progress: not started');
        app.lblProgress.Layout.Row = 1;
        app.lblProgress.Layout.Column = 4;

        % ---------- Row 8: peak table, narrower than the full page ----------
        row8 = uigridlayout(main, [1 2]);
        row8.Layout.Row = 8;
        row8.ColumnWidth = {commonControlWidth,'1x'};
        row8.RowHeight = {'1x'};
        row8.Padding = [0 0 0 0];
        row8.ColumnSpacing = 0;
        app.fitRow8 = row8;

        app.tblPeaks = uitable(row8, ...
            'ColumnName', {'Use Peak','PeakID','Frequency [GHz]','Peak Value','Status'}, ...
            'ColumnEditable', [true false false false false], ...
            'FontName', 'Times New Roman', ...
            'FontSize', 21, ...
            'CellEditCallback', @peakTableEdited);
        app.tblPeaks.Layout.Row = 1;
        app.tblPeaks.Layout.Column = 1;
    end


    function createResultTab()
        app.pageResults = uipanel(app.pageStack, 'BorderType', 'none');
        app.pageResults.Layout.Row = 1;
        app.pageResults.Layout.Column = 1;
        tab = app.pageResults;

        g = uigridlayout(tab, [4 1]);
        g.RowHeight = {38, 40, 180, '1x'};
        g.ColumnWidth = {'1x'};
        g.Padding = [12 8 12 6];
        g.RowSpacing = 6;
        g.ColumnSpacing = 0;
        app.resultGrid = g;

        row1 = uigridlayout(g, [1 8]);
        row1.Layout.Row = 1;
        row1.ColumnWidth = {150,190,190,'1x',1,1,1,1};
        row1.RowHeight = {'1x'};
        row1.Padding = [0 0 0 0];
        row1.ColumnSpacing = 6;
        app.resultRow1 = row1;

        app.btnSave = uibutton(row1, 'Text', 'Save Results', 'ButtonPushedFcn', @saveResults);
        app.btnSave.Layout.Row = 1;
        app.btnSave.Layout.Column = 1;

        app.btnOpenImpFig = uibutton(row1, 'Text', 'Open Impedance Figure', 'ButtonPushedFcn', @openImpFigure);
        app.btnOpenImpFig.Layout.Row = 1;
        app.btnOpenImpFig.Layout.Column = 2;

        app.btnOpenWakeFig = uibutton(row1, 'Text', 'Open Wake Figure', 'ButtonPushedFcn', @openWakeFigure);
        app.btnOpenWakeFig.Layout.Row = 1;
        app.btnOpenWakeFig.Layout.Column = 3;

        app.lblResultSummary = uilabel(g, 'Text', 'Result: none', 'FontColor', [0 0.25 0.6]);
        app.lblResultSummary.Layout.Row = 2;
        app.lblResultSummary.Layout.Column = 1;

        row3 = uigridlayout(g, [1 2]);
        row3.Layout.Row = 3;
        row3.ColumnWidth = {820,'1x'};
        row3.RowHeight = {'1x'};
        row3.Padding = [0 0 0 0];
        row3.ColumnSpacing = 0;
        app.resultRow3 = row3;

        app.tblResults = uitable(row3, ...
            'ColumnName', {'Mode','Frequency [GHz]','A','Q','R/Q [Ω/m]','R_s [Ω/m]'}, ...
            'ColumnEditable', false(1,6), ...
            'FontName', 'Times New Roman', ...
            'FontSize', 20);
        app.tblResults.Layout.Row = 1;
        app.tblResults.Layout.Column = 1;
    end

% ========================= Callbacks =========================
    function selectMainTab(tabName)
        app.currentPage = char(tabName);
    
        pages = {
            app.pageFiles
            app.pageFit
            app.pageResults
        };
    
        for k = 1:numel(pages)
            pages{k}.Visible = 'off';
        end
    
        switch string(tabName)
            case "Files"
                app.pageFiles.Visible = 'on';
            case {"Fit Range", "PSO Settings", "PSO Fitting"}
                app.currentPage = 'PSO Fitting';
                app.pageFit.Visible = 'on';
            case "Results"
                app.pageResults.Visible = 'on';
        end
    
        updateTabButtonStyle();

        if isfield(app, 'axWake') && isvalid(app.axWake) && ...
                isfield(app, 'axImp') && isvalid(app.axImp)
            updatePlots();
        end
    end
  

    function updateTabButtonStyle()
        btns = [
            app.btnTabFiles
            app.btnTabFit
            app.btnTabResults
        ];
    
        for k = 1:numel(btns)
            btns(k).FontName = 'Times New Roman';
            btns(k).FontSize = 22;
            btns(k).FontWeight = 'bold';
            btns(k).BackgroundColor = [0.94 0.94 0.94];
            btns(k).FontColor = [0 0 0];
        end
    
        currentPage = string(app.currentPage);

        if currentPage == "Files"
            activeBtn = app.btnTabFiles;
        elseif currentPage == "PSO Fitting" || currentPage == "Fit Range" || currentPage == "PSO Settings"
            activeBtn = app.btnTabFit;
        elseif currentPage == "Results"
            activeBtn = app.btnTabResults;
        else
            return;
        end
    
        activeBtn.BackgroundColor = [0.80 0.88 1.00];
        activeBtn.FontColor = [0 0.15 0.45];

        if isfield(app, 'tblPeaks') && isvalid(app.tblPeaks)
            app.tblPeaks.FontSize = 21;
        end
    end

    function browseWake(~,~)
    % Internal processing note.
        cleanupObj = onCleanup(@() bringAppToFront());
    
        [file,path] = uigetfile( ...
            {'*.txt;*.dat;*.csv','Data files (*.txt,*.dat,*.csv)'; '*.*','All files'}, ...
            'Select Wake File', ...
            getStartFolder('wake'));
    
        if isequal(file,0)
            return;
        end
    
        app.edWakeFile.Value = fullfile(path,file);
    
        % Internal processing note.
        app.userPref.lastWakeFolder = path;
    
        % Internal processing note.
        app.userPref.lastImpedanceFolder = path;
    
        saveUserPrefs();
    
        updateDefaultResultPath();
        logOperation(['Selected wake file: ' app.edWakeFile.Value]);
    
        bringAppToFront();
    end

    function chooseWakeToImpedanceMode(~,~)
        app.ddImpSource.Value = 'Wake-to-Impedance';
        app.edImpFile.Editable = 'off';
        convertWakeToImpedanceFromGUI();
    end

    function chooseBrowseImpedanceMode(~,~)
        app.ddImpSource.Value = 'Browse';
        app.edImpFile.Editable = 'on';
        browseImp();
    end

    function browseImp(~,~)
        if isfield(app, 'ddImpSource') && isWakeToImpedanceMode()
            convertWakeToImpedanceFromGUI();
            return;
        end

        % Internal processing note.
        cleanupObj = onCleanup(@() bringAppToFront()); %#ok<NASGU>
    
        startFolder = getImpedanceStartFolder();
    
        [file,path] = uigetfile( ...
            {'*.txt;*.dat;*.csv','Data files (*.txt,*.dat,*.csv)'; '*.*','All files'}, ...
            'Select Impedance File', ...
            startFolder);
    
        if isequal(file,0)
            return;
        end
    
        app.edImpFile.Value = fullfile(path,file);
        
        % Internal processing note.
        app.impedanceGeneratedFromWake = false;
        
        % Internal processing note.
        app.userPref.lastImpedanceFolder = path;
            
        saveUserPrefs();
    
        logOperation(['Selected impedance file: ' app.edImpFile.Value]);
    
        bringAppToFront();
    end

    function mainSettingsChanged(~,~)
        % Internal processing note.
        syncBroadbandSigmaFromMain();
    
        % Internal processing note.
        if isfield(app, 'ddImpSource') && isWakeToImpedanceMode()
            
            app.edImpFile.Value = '';
            app.impedanceGeneratedFromWake = false;
        end
    
        % Internal processing note.
        app.data = [];
        app.fitData = [];
        app.peakInfo = [];
        app.result = [];
        app.broadbandResult = [];
    
        if isfield(app, 'tblBroadbandCalc') && isvalid(app.tblBroadbandCalc)
            app.tblBroadbandCalc.Data = {};
        end
        if isfield(app, 'tblResults') && isvalid(app.tblResults)
            app.tblResults.Data = {};
        end
        if isfield(app, 'tblPeaks') && isvalid(app.tblPeaks)
            app.tblPeaks.Data = {};
        end
        if isfield(app, 'lblResultSummary') && isvalid(app.lblResultSummary)
            app.lblResultSummary.Text = 'Result: none';
        end
    
        updateStatus('Main settings updated: previous data have been cleared. Please reload data or regenerate impedance.');
    end

    function syncBroadbandSigmaFromMain()
        % Internal processing note.
        % Internal processing note.
        % Internal processing note.
        %
        % Internal processing note.
        % Internal processing note.
    
        if isfield(app, 'edBroadbandSigmaMin') && isvalid(app.edBroadbandSigmaMin)
            app.edBroadbandSigmaMin.Value = app.edSigmaZ.Value;
        end
    
        if isfield(app, 'ddBroadbandSigmaUnit') && isvalid(app.ddBroadbandSigmaUnit)
            app.ddBroadbandSigmaUnit.Value = app.ddSigmaZUnit.Value;
        end
    end

    function tf = isWakeToImpedanceMode()
        if ~isfield(app, 'ddImpSource') || ~isvalid(app.ddImpSource)
            tf = false;
            return;
        end

        v = string(app.ddImpSource.Value);
        tf = any(strcmpi(v, ["Wake-to-Impedance", "wake-to-impedance"]));
    end

    function impedanceSourceChanged(~,~)
        if isWakeToImpedanceMode()
            app.edImpFile.Editable = 'off';
            updateStatus('Impedance source switched to wake-to-impedance conversion. Click Wake to Impedance to generate and fill the impedance file automatically.');
        else
            app.edImpFile.Editable = 'on';
            updateStatus('Impedance source switched to browse mode. Please select an existing impedance file with Impedance Browse.');
        end
    end

    function convertWakeToImpedanceFromGUI()
        if strlength(strtrim(string(app.edWakeFile.Value))) == 0
            uialert(app.fig, 'Please select a wake-potential file first.', 'Notice');
            return;
        end

        try
            settings = collectBasicSettings();
            [outFile, info] = wakeFileToImpedanceFile(app.edWakeFile.Value, settings);

            app.edImpFile.Value = outFile;
            app.impedanceGeneratedFromWake = true;
            
            % Internal processing note.
            % Internal processing note.
            % Internal processing note.
            % Internal processing note.
            % Internal processing note.
            app.ddImpFileUnit.Value = 'GHz';
            app.ddImpYFileUnit.Value = 'Ω';
            
            % Internal processing note.
            % Internal processing note.
            % Internal processing note.
            
            app.userPref.lastImpedanceFolder = fileparts(outFile);
            saveUserPrefs();
            updateStatus(sprintf('Wake-to-impedance conversion complete: pass 1 has %d points, pass 2 has %d points; the pass-2 file has been filled into the impedance field.', ...
                info.firstPointCount, info.secondPointCount));
            logOperation(['Wake-to-impedance conversion complete: ' outFile]);
            showEnglishOKMessage(sprintf(['Two impedance files have been generated:\n\n', ...
                'Pass 1 uniform impedance:\n%s\n\n', ...
                'Pass 2 peak-refined impedance:\n%s\n\n', ...
                'Frequency range: %.4g to %.4g GHz\n', ...
                'Pass 1 points: %d\nPass 2 points: %d\n\n', ...
                'The pass-2 file has been filled into the impedance field for subsequent fitting.'], ...
                info.firstImpFile, info.secondImpFile, ...
                info.fMin_Hz/1e9, info.fMax_Hz/1e9, ...
                info.firstPointCount, info.secondPointCount), ...
                'Wake-to-Impedance Conversion Complete');
        catch ME
            showError(ME);
        end
    end

    function readData(~,~)
        try
            settings = collectBasicSettings();
            if isfield(app, 'ddImpSource') && isWakeToImpedanceMode()

                if strlength(strtrim(string(app.edImpFile.Value))) == 0 || ~isfile(app.edImpFile.Value)
                    [outFile, info] = wakeFileToImpedanceFile(app.edWakeFile.Value, settings);
                    app.edImpFile.Value = outFile;
                    app.impedanceGeneratedFromWake = true;
            
                    logOperation(sprintf('Automatically generated impedance before loading: %s, frequency %.4g to %.4g GHz, %d points', ...
                        outFile, info.fMin_Hz/1e9, info.fMax_Hz/1e9, info.pointCount));
                end
            
                % Internal processing note.
                app.ddImpFileUnit.Value = 'GHz';
                app.ddImpYFileUnit.Value = 'Ω';
                
                % Internal processing note.
                % Internal processing note.
                % Internal processing note.
                settings.impedanceFreqUnit = 'GHz';
                settings.impedanceYUnit = 'Ω';
                v = string(app.ddImpComponent.Value);
                if any(strcmpi(v, ["Real", "ReZ"]))
                    settings.impedanceComponent = "Real";
                elseif any(strcmpi(v, ["Abs","Magnitude","Absolute"]))
                    settings.impedanceComponent = "Abs";
                else
                    settings.impedanceComponent = v;  % Internal processing note.
                end
                
                % Internal processing note.
                settings.impedanceHeaderLines = 1;
            end
            app.data = readPSOInputData(app.edWakeFile.Value, app.edImpFile.Value, settings);
            
            app.result = [];
            app.peakInfo = [];
            app.fitData = [];

            
            updateDefaultResultPath();

            % Internal processing note.
            updateFitRangeFromWakeData();
            
            % Internal processing note.
            updatePeakFrequencyRangeFromData();

            % Internal processing note.
            updateAmaxFromWakeData();
            
            updateStatus('Data loaded and units standardized.');
            logOperation('Data loaded successfully and units standardized');
            
            tryLoadExistingResult();
            updatePlots();
            
            % Internal processing note.
            if isfield(app.data, 'unitMessage') && strlength(string(app.data.unitMessage)) > 0
                showAutoMessage(app.data.unitMessage, 'Data Unit Processing Complete', 30);
            end
        catch ME
            showError(ME);
        end
    end


    function calculateBroadbandFactors(~,~)
        if isempty(app.data)
            uialert(app.fig, 'Please load impedance data first.', 'Notice');
            return;
        end
    
        try
            settings = collectBasicSettings();
            settings.f0_Hz = parseNumericField(app.edF0, 'Base Frequency f0') * unitScaleFrequency(app.ddF0Unit.Value);
    
            % Internal processing note.
            sigmaZList_m = collectBroadbandSigmaList();
            settings.sigmaZList_m = sigmaZList_m(:);
    
            app.broadbandResult = computeBroadbandFactors(app.data, settings);
    
            refreshBroadbandTables();
    
            updateStatus(sprintf('Broadband-factor calculation complete: %d bunch lengths were calculated.', numel(sigmaZList_m)));
            logOperation(sprintf('Broadband-factor calculation complete: %d bunch lengths', numel(sigmaZList_m)));
    
        catch ME
            showError(ME);
        end
    end
    
    function sigmaZList_m = collectBroadbandSigmaList()
        % Internal processing note.
        baseSigma_m = parseNumericField(app.edSigmaZ, 'Bunch length on the Files tab') * unitScaleLength(app.ddSigmaZUnit.Value);
    
        if baseSigma_m <= 0
            error('Bunch length on the Files tab must be greater than 0.');
        end
    
        scanUnit = app.ddBroadbandSigmaUnit.Value;
        scaleToM = unitScaleLength(scanUnit);
    
        minTxt = strtrim(string(app.edBroadbandSigmaMin.Value));
        maxTxt = strtrim(string(app.edBroadbandSigmaMax.Value));
        stepTxt = strtrim(string(app.edBroadbandSigmaStep.Value));
    
        % Internal processing note.
        if strlength(minTxt) == 0
            sigmaMin_m = baseSigma_m;
        else
            sigmaMin_m = parseNumericText(minTxt, 'sigma Min') * scaleToM;
        end
    
        % Internal processing note.
        if strlength(maxTxt) == 0
            sigmaMax_m = sigmaMin_m;
        else
            sigmaMax_m = parseNumericText(maxTxt, 'sigma Max') * scaleToM;
        end
    
        tol = 1e-15;
    
        if sigmaMin_m + tol < baseSigma_m
            error('The minimum bunch length for broadband-factor scanning cannot be smaller than the bunch length set on the Files tab.');
        end
    
        if sigmaMax_m + tol < sigmaMin_m
            error('sigma Max must be greater than or equal to sigma Min.');
        end
    
        % Internal processing note.
        if abs(sigmaMax_m - sigmaMin_m) <= tol
            sigmaZList_m = sigmaMin_m;
            return;
        end
    
        if strlength(stepTxt) == 0
            error('sigma Step must be set when sigma Max is greater than sigma Min.');
        end
    
        sigmaStep_m = parseNumericText(stepTxt, 'sigma Step') * scaleToM;
    
        if sigmaStep_m <= 0
            error('sigma Step must be greater than 0.');
        end
    
        sigmaZList_m = (sigmaMin_m:sigmaStep_m:sigmaMax_m).';
    
        if isempty(sigmaZList_m)
            sigmaZList_m = sigmaMin_m;
        end
    end
    
    function v = parseNumericText(txt, fieldName)
        txt = strtrim(string(txt));
        if strlength(txt) == 0
            error('%s cannot be empty.', fieldName);
        end
    
        v = str2double(txt);
        if isnan(v) || ~isfinite(v)
            error('%s must be a finite numeric value.', fieldName);
        end
    end

    function applyFitRange(varargin)
        if isempty(app.data)
            uialert(app.fig, 'Please load data first.', 'Notice');
            return;
        end
    
        try
            fs = collectFitSettings();
            app.fitData = prepareWakeFitData(app.data.wakeRaw, fs);
            updateAmaxFromWakeData();
            updateStatus(sprintf('Fit range applied: %d uniformly spaced fitting points generated.', fs.pointCount));
    
            logOperation(sprintf('Fit range applied: %g to %g %s, sample points %d', ...
                fs.start, fs.end, fs.unit, fs.pointCount));
    
            updatePlots();
    
        catch ME
            showError(ME);
        end
    end

    function detectPeaks(~,~)
        if isempty(app.data)
            uialert(app.fig, 'Please load data first.', 'Notice');
            return;
        end
    
        try
            ps = collectPeakSettings();
    
            % Internal processing note.
            app.peakInfo = detectImpedancePeaks( ...
                app.data.impedanceRaw.f_Hz, ...
                app.data.impedanceRaw.value, ...
                ps);

            if ~isempty(app.peakInfo) && isfield(app.peakInfo, 'use')
                app.peakInfo.status = strings(numel(app.peakInfo.use), 1);
                app.peakInfo.status(app.peakInfo.use) = "Use";
                app.peakInfo.status(~app.peakInfo.use) = "Ignored";
            end
    
            refreshPeakTable();
    
            updateStatus(sprintf('%d impedance peaks detected.', numel(app.peakInfo.id)));
            logOperation(sprintf('Detected impedance peaks: %d total', numel(app.peakInfo.id)));
    
            updatePlots();
    
        catch ME
            showError(ME);
        end
    end

    function applyPeakTable(varargin)
        if isempty(app.peakInfo)
            return;
        end
    
        d = app.tblPeaks.Data;
        if isempty(d)
            return;
        end
    
        % Internal processing note.
        app.peakInfo.use = getUseColumnFromPeakTable(d);
        app.peakInfo.status = strings(numel(app.peakInfo.use),1);
        app.peakInfo.status(app.peakInfo.use) = "Use";
        app.peakInfo.status(~app.peakInfo.use) = "Ignored";
    
        refreshPeakTable();
    
        logOperation(sprintf('Peak table applied: %d peaks used, %d peaks ignored', ...
            sum(app.peakInfo.use), sum(~app.peakInfo.use)));
    
        updatePlots();
    end

    function peakTableEdited(~,~)
        applyPeakTable();
    end

    function applyGlobalBounds(~,~)
        generateDefaultBounds();
        logOperation('Generate PSO Bounds');
    end

    function aiBounds(~,~)
        try
            if isempty(app.tblBounds.Data)
                uialert(app.fig,'Please detect impedance peaks and generate the bounds table first.','Notice'); return;
            end
            uialert(app.fig,'The AI bounds-suggestion interface is reserved but not implemented in this version.','AI Interface');
            logOperation('Clicked AI bounds-suggestion button');
        catch ME
            showError(ME);
        end
    end

    function runPSO(~,~)
        if isempty(app.data) || isempty(app.fitData) || isempty(app.peakInfo)
            uialert(app.fig,'Please load data, set the fitting range, and detect impedance peaks first.','Notice'); return;
        end
        try
            app.stopRequested = false;
            generateDefaultBounds();
            settings = collectRunSettings();
            app.lblProgress.Text = 'Progress: starting PSO...';
            logOperation('Started PSO fitting');
            drawnow;
            app.result = runPSOFitting(app.data, app.fitData, app.peakInfo, settings, @progressUpdate, @() app.stopRequested);
            updateResultsTable();
            updatePlots();
            updateStatus('PSO fitting complete.');
            logOperation(sprintf('PSO fitting complete: fval = %.6g, normalized error = %.6g', app.result.fval, app.result.normalizedError));
            if app.cbAutoSave.Value
                saveResults();
            end
        catch ME
            showError(ME);
        end
    end

    function stopPSO(~,~)
        app.stopRequested = true;
        app.lblProgress.Text = 'Progress: force stop requested; stopping at the next iteration callback.';
        logOperation('Requested PSO stop');
        drawnow;
    end

    function progressUpdate(info)
        if isfield(info,'iteration') && isfield(info,'bestFval')
            app.lblProgress.Text = sprintf('Progress: iter %g, fval = %.6g, error = %.6g', info.iteration, info.bestFval, info.normalizedError);
        end
        if isfield(info,'currentWakeFit') && ~isempty(info.currentWakeFit)
            plotCurrentWakeFit(info.currentWakeFit);
        end
        drawnow limitrate;
    end

    function saveResults(varargin)
        if isempty(app.result)
            uialert(app.fig,'There are no PSO results to save.','Notice'); return;
        end
        try
            folder = getResultFolder();
            if ~exist(folder,'dir'); mkdir(folder); end
            settings = app.result.settings;
            savePSOResults(app.result, app.data, settings, folder, app.broadbandResult);
            saveCurrentFigures(folder);
            app.currentSaveFolder = folder;
            app.lblResultPath.Text = ['Result path: ' folder];
            updateStatus('Results saved.');
            logOperation(['Saved results: ' folder]);
        catch ME
            showError(ME);
        end
    end

    function openImpFigure(~,~)
        openSavedResultFigure('impedance_fit.png', 'impedance figure');
    end

    function openWakeFigure(~,~)
        openSavedResultFigure('wake_fit.png', 'wake figure');
    end

    function openSavedResultFigure(fileName, figureName)
        if isempty(app.result)
            uialert(app.fig, 'There are no saved PSO results to open. Please run and save the fitting first.', 'Notice');
            return;
        end

        folder = app.currentSaveFolder;
        if isempty(folder)
            folder = getResultFolder();
        end
        if ~exist(folder, 'dir')
            mkdir(folder);
        end

        targetFile = fullfile(folder, fileName);
        if ~isfile(targetFile)
            saveCurrentFigures(folder);
        end

        if ~isfile(targetFile)
            uialert(app.fig, ['The saved ' figureName ' was not found. Please save the results first.'], 'Notice');
            return;
        end

        openExternalFile(targetFile);
    end

    function openExternalFile(filePath)
        if ispc
            winopen(filePath);
        elseif ismac
            system(sprintf('open "%s"', filePath));
        else
            system(sprintf('xdg-open "%s"', filePath));
        end
    end

    function openResultFolder(~,~)
        folder = getResultFolder();
        if exist(folder,'dir')
            if ispc
                winopen(folder);
            elseif ismac
                system(sprintf('open "%s"', folder));
            else
                system(sprintf('xdg-open "%s"', folder));
            end
        else
            uialert(app.fig,'The result folder does not exist yet.','Notice');
        end
    end

    function forceRerun(~,~)
        app.forceRerun = true;
        updateStatus('Force rerun enabled: PSO will run again even if previous results exist.');
        logOperation('Force rerun enabled');
    end

    function directionChanged(~,~)
        if strcmp(directionValue(), 'transverse')
            app.edOffset.Enable = 'on';
            app.ddOffsetUnit.Enable = 'on';
    
            if isfield(app, 'lblOffsetHint')
                app.lblOffsetHint.Text = 'Transverse wake will be normalized by offset';
                app.lblOffsetHint.FontColor = [0.25 0.25 0.25];
            end
        else
            app.edOffset.Enable = 'off';
            app.ddOffsetUnit.Enable = 'off';
    
            if isfield(app, 'lblOffsetHint')
                app.lblOffsetHint.Text = 'Longitudinal fitting does not use transverse offset';
                app.lblOffsetHint.FontColor = [0.45 0.45 0.45];
            end
        end
    
        mainSettingsChanged();
        logOperation(['Fitting direction changed to: ' char(app.ddDirection.Value)]);
    end

    function displayModeChanged(varargin)
        updateDisplayControls();
        updatePlots();
    end

    function updateDisplayControls()
        if isfield(app, 'ddImpDisplayMode')
            impCustom = strcmp(app.ddImpDisplayMode.Value, 'Custom');
            app.edImpXMin.Enable = onOff(impCustom);
            app.edImpXMax.Enable = onOff(impCustom);
            app.btnApplyImpView.Enable = onOff(impCustom);
        end
        if isfield(app, 'ddWakeDisplayMode')
            wakeCustom = strcmp(app.ddWakeDisplayMode.Value, 'Custom');
            app.edWakeXMin.Enable = onOff(wakeCustom);
            app.edWakeXMax.Enable = onOff(wakeCustom);
            app.btnApplyWakeView.Enable = onOff(wakeCustom);
        end
    end

    function out = onOff(tf)
        if tf
            out = 'on';
        else
            out = 'off';
        end
    end

% Internal processing note.
    function settings = collectBasicSettings()
        settings = struct();
    
        settings.headerLines = parseIntegerField(app.edHeaderLines, 'Skip First N Lines');
    
        % Internal processing note.
        settings.wakeXUnit = app.ddWakeFileUnit.Value;
        settings.wakeYUnit = app.ddWakeYFileUnit.Value;
        settings.impedanceFreqUnit = app.ddImpFileUnit.Value;
        settings.impedanceYUnit = app.ddImpYFileUnit.Value;
        settings.impedanceComponent = app.ddImpComponent.Value;
        settings.sigmaZ_m = parseNumericField(app.edSigmaZ, 'Bunch Length') * unitScaleLength(app.ddSigmaZUnit.Value);
        if settings.sigmaZ_m <= 0
            error('Bunch length must be greater than 0.');
        end
        settings.convertWakePointCount = app.defaults.convertWakePointCount;
        settings.convertFreqPointCount = app.defaults.convertFreqPointCount;
        settings.adaptivePeakCount = app.defaults.adaptivePeakCount;
        settings.adaptiveRefineFactor = app.defaults.adaptiveRefineFactor;
        settings.adaptiveHalfWidthBins = app.defaults.adaptiveHalfWidthBins;
        settings.adaptiveMaxFreqPointCount = app.defaults.adaptiveMaxFreqPointCount;
        settings.sigmaZ = parseNumericField(app.edSigmaZ, 'Bunch Length');
        settings.sigmaZUnit = app.ddSigmaZUnit.Value;
        
        % Internal processing note.
        % Internal processing note.
        if isfield(app, 'impedanceGeneratedFromWake') && app.impedanceGeneratedFromWake
            settings.impedanceHeaderLines = 1;
        else
            settings.impedanceHeaderLines = settings.headerLines;
        end
    
        % Internal processing note.
        settings.direction = directionValue();
    
        % Internal processing note.
        if strcmpi(settings.direction, 'transverse')
            settings.offset_m = parseNumericField(app.edOffset, 'Transverse Offset') * unitScaleLength(app.ddOffsetUnit.Value);
            if settings.offset_m <= 0
                error('Transverse offset must be greater than 0.');
            end
            settings.offsetValue = parseNumericField(app.edOffset, 'Transverse Offset');
            settings.offsetUnit = app.ddOffsetUnit.Value;
        else
            settings.offset_m = 1;
            settings.offsetValue = 1;
            settings.offsetUnit = 'm';
        end
    end

    function fs = collectFitSettings()
        fs = struct();
    
        fs.start = parseNumericField(app.edFitStart, 'Fit Start');
        fs.end = parseNumericField(app.edFitEnd, 'Fit End');
        fs.pointCount = parseIntegerField(app.edFitPointCount, 'Fit Sample Points');
        fs.unit = app.ddFitUnit.Value;
    
        if fs.pointCount < 2
            error('Fit sample points must be at least 2.');
        end
    end

    function ps = collectPeakSettings()
        scale = unitScaleFrequency(app.ddPeakFreqUnit.Value);
    
        ps = struct();
        ps.minPeakHeight = parseNumericField(app.edMinPeakHeight, 'Peak Height Threshold');
        ps.minPeakDistance = parseIntegerField(app.edMinPeakDistance, 'Minimum Peak Distance');
        ps.freqMin_Hz = parseNumericField(app.edPeakFreqMin, 'Frequency Min') * scale;
        ps.freqMax_Hz = parseInfText(app.edPeakFreqMax.Value, 'Frequency Max') * scale;
    
        % Internal processing note.
        % Internal processing note.
        ps.deleteFirstN = 0;
        ps.maxPeaks = Inf;
    end

    function settings = collectRunSettings()
        settings = collectBasicSettings();
        settings.bounds = getBoundsTable();
        settings.swarmSize = parseIntegerField(app.edSwarmSize, 'Swarm Size');
        settings.maxIterations = parseIntegerField(app.edMaxIter, 'Max Iterations');
        settings.functionTolerance = parseNumericField(app.edTol, 'Tolerance');
        settings.displayMode = 'iter';
        settings.sigmaZ_m = parseNumericField(app.edSigmaZ, 'Bunch Length') * unitScaleLength(app.ddSigmaZUnit.Value);
        
        % Internal processing note.
        settings.wakeChargeScale = 1e12;
        
        settings.resultSuffix = app.edSuffix.Value;
        settings.fitSettings = collectFitSettings();
        settings.peakSettings = collectPeakSettings();
    end

    function dirVal = directionValue()
        v = string(app.ddDirection.Value);
    
        if any(strcmpi(v, ["Transverse", "transverse"]))
            dirVal = 'transverse';
        elseif any(strcmpi(v, ["Longitudinal", "longitudinal"]))
            dirVal = 'longitudinal';
        else
            error('Unknown fitting direction: %s.', v);
        end
    end

    function T = getBoundsTable()
        d = app.tblBounds.Data;
        if isempty(d)
            error('The PSO bounds table is empty. Please detect impedance peaks first.');
        end

        if istable(d)
            M = table2array(d);
        elseif iscell(d)
            M = zeros(size(d));
            for ii = 1:size(d,1)
                for jj = 1:size(d,2)
                    M(ii,jj) = toDouble(d{ii,jj});
                end
            end
        elseif isnumeric(d) || islogical(d)
            M = double(d);
        else
            M = str2double(string(d));
        end

        if size(M,2) < 6
            error('The PSO bounds table has too few columns. It should include Mode, Frequency, A_min, A_max, Q_min, and Q_max.');
        end

        if any(~isfinite(M(:,3:6)), 'all')
            error('The PSO bounds table contains non-finite values. Please check A_min, A_max, Q_min, and Q_max.');
        end
        if any(M(:,3) >= M(:,4)) || any(M(:,5) >= M(:,6))
            error('Invalid PSO bounds: each lower bound must be smaller than its upper bound.');
        end
        if strcmp(directionValue(), 'longitudinal') && any(M(:,5) <= 0.5)
            error('The longitudinal formula requires Q > 0.5. Please set Q Min greater than 0.5.');
        end

        T = table(M(:,1), M(:,2), M(:,3), M(:,4), M(:,5), M(:,6), ...
            'VariableNames', {'Mode','Frequency','A_min','A_max','Q_min','Q_max'});
    end

% Internal processing note.
    function refreshPeakTable()
        if isempty(app.peakInfo) || isempty(app.peakInfo.id)
            app.tblPeaks.Data = {};
            return;
        end
    
        % Internal processing note.
        fShow = app.peakInfo.frequency_Hz / 1e9;
    
        n = numel(app.peakInfo.id);
        d = cell(n,5);
    
        for k = 1:n
            d{k,1} = logical(app.peakInfo.use(k));
            d{k,2} = app.peakInfo.id(k);
            d{k,3} = sprintf('%.9g', fShow(k));
            d{k,4} = sprintf('%.9g', app.peakInfo.value(k));
            d{k,5} = char(app.peakInfo.status(k));
        end
    
        app.tblPeaks.Data = d;
    end

    function generateDefaultBounds()
        if isempty(app.peakInfo) || isempty(app.peakInfo.id)
            app.tblBounds.Data = {};
            return;
        end
    
        useMask = logical(app.peakInfo.use(:));
        ids = app.peakInfo.id(useMask);
    
        % Internal processing note.
        fShow = app.peakInfo.frequency_Hz(useMask) / 1e9;
    
        n = numel(ids);
        d = cell(n,6);
    
        for k = 1:n
            d{k,1} = ids(k);
            d{k,2} = fShow(k);
            d{k,3} = parseNumericField(app.edAmin, 'A Min');
            d{k,4} = parseNumericField(app.edAmax, 'A Max');
            d{k,5} = parseNumericField(app.edQmin, 'Q Min');
            d{k,6} = parseNumericField(app.edQmax, 'Q Max');
        end
    
        app.tblBounds.Data = d;
    end

    function updateResultsTable()
        if isempty(app.result)
            app.tblResults.Data = {};
            app.lblResultSummary.Text = 'Result: none';
            return;
        end
    
        n = numel(app.result.fr_Hz);
    
        fr_Hz = app.result.fr_Hz(:);
        A = app.result.A(:);
        Q = app.result.Q(:);
        RoverQ = app.result.RoverQ(:);
        Rs = RoverQ .* Q;
    
        % Internal processing note.
        [freqScale, freqUnit] = chooseFrequencyDisplayUnit(fr_Hz);
        frShow = fr_Hz / freqScale;
    
        % Internal processing note.
        if strcmpi(directionValue(), 'transverse')
            baseImpUnit = 'Ω/m';
        else
            baseImpUnit = 'Ω';
        end
    
        % Internal processing note.
        [rqScale, rqUnit] = chooseImpedanceDisplayUnit(RoverQ, baseImpUnit);
        [rsScale, rsUnit] = chooseImpedanceDisplayUnit(Rs, baseImpUnit);
    
        RoverQShow = RoverQ / rqScale;
        RsShow = Rs / rsScale;
    
        d = cell(n,6);
        for k = 1:n
            d{k,1} = k;
            d{k,2} = frShow(k);
            d{k,3} = A(k);
            d{k,4} = Q(k);
            d{k,5} = RoverQShow(k);
            d{k,6} = RsShow(k);
        end
    
        app.tblResults.ColumnName = { ...
            'Mode', ...
            ['Fre [' freqUnit ']'], ...
            'A', ...
            'Q', ...
            ['R/Q [' rqUnit ']'], ...
            ['R_s [' rsUnit ']']};
    
        app.tblResults.Data = d;
    
        app.lblResultSummary.Text = sprintf( ...
            'Result: %d modes, fval = %.6g, normalized error = %.6g', ...
            n, app.result.fval, app.result.normalizedError);
    end

    function refreshBroadbandTables()
        if isempty(app.broadbandResult) || ...
                ~isfield(app.broadbandResult, 'calculated') || ...
                ~app.broadbandResult.calculated
    
            if isfield(app, 'tblBroadbandCalc')
                app.tblBroadbandCalc.Data = {};
            end
            return;
        end
    
        br = app.broadbandResult;
        sigmaZ_mm = br.sigmaZ_mm(:);
        nSigma = numel(sigmaZ_mm);
    
        sigmaText = cell(1, nSigma);
        for k = 1:nSigma
            sigmaText{k} = sprintf('%.6g', sigmaZ_mm(k));
        end
    
        if strcmpi(br.direction, 'longitudinal')
            [lossValues, lossUnit] = formatVpCVectorForTable(br.lossFactor_VpC(:), 'V/pC');
            [zeffValues, zeffUnit] = formatOhmVectorForTable(br.effectiveImpedance_Ohm(:));
    
            d = cell(3, nSigma + 1);
            d(1,:) = [{'Sigma [mm]'}, sigmaText];
            d(2,:) = [{sprintf('Loss factor [%s]', lossUnit)}, lossValues(:).'];
            d(3,:) = [{sprintf('Effective impedance [%s]', zeffUnit)}, zeffValues(:).'];
    
        elseif strcmpi(br.direction, 'transverse')
            [kickValues, kickUnit] = formatVpCVectorForTable(br.kickFactor_VpC_per_m(:), 'V/pC/m');
    
            d = cell(2, nSigma + 1);
            d(1,:) = [{'Sigma [mm]'}, sigmaText];
            d(2,:) = [{sprintf('Kick factor [%s]', kickUnit)}, kickValues(:).'];
    
        else
            d = {};
        end
    
        if isfield(app, 'tblBroadbandCalc')
            app.tblBroadbandCalc.ColumnName = repmat({''}, 1, size(d,2));
            app.tblBroadbandCalc.Data = d;
        end
    end
    
    function [values, unitText] = formatVpCVectorForTable(valuesVpC, baseUnit)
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
            values{i} = formatDisplayNumberForTable(valuesVpC(i) * scale);
        end
    end
    
    function [values, unitText] = formatOhmVectorForTable(valuesOhm)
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
            values{i} = formatDisplayNumberForTable(valuesOhm(i) * scale);
        end
    end
    
    function txt = formatDisplayNumberForTable(x)
        if ~isfinite(x)
            txt = 'NaN';
            return;
        end
    
        if abs(x) ~= 0 && abs(x) < 0.01
            txt = sprintf('%.6e', x);
        else
            txt = sprintf('%.6g', x);
        end
    end
    

    function [valueText, unitText] = formatVpCValue(valueVpC, baseUnit)
        % Internal processing note.
        % Internal processing note.
        %   abs(value) < 0.1 V/pC      -> mV/pC
        %   abs(value) >= 0.1 V/pC     -> V/pC
        % Internal processing note.
        %
        % Internal processing note.
    
        if ~isfinite(valueVpC)
            valueText = 'NaN';
            unitText = baseUnit;
            return;
        end
    
        absVal = abs(valueVpC);
    
        if absVal < 0.1
            valueShow = valueVpC * 1e3;
    
            if strcmp(baseUnit, 'V/pC/m')
                unitText = 'mV/pC/m';
            else
                unitText = 'mV/pC';
            end
    
            if abs(valueShow) ~= 0 && abs(valueShow) < 0.01
                valueText = sprintf('%.6e', valueShow);
            else
                valueText = sprintf('%.6g', valueShow);
            end
        else
            valueShow = valueVpC;
            unitText = baseUnit;
    
            valueText = sprintf('%.6g', valueShow);
        end
    end
    
    function [valueText, unitText] = formatOhmByMilliThreshold(valueOhm)
        % Internal processing note.
        % Internal processing note.
        % Internal processing note.
        %   <= 100 mΩ                 -> mΩ
        % Internal processing note.
    
        if ~isfinite(valueOhm)
            valueText = 'NaN';
            unitText = 'Ω';
            return;
        end
    
        absVal = abs(valueOhm);
    
        if absVal > 0.1
            valueText = sprintf('%.6g', valueOhm);
            unitText = 'Ω';
        else
            valueShow = valueOhm * 1e3;
            unitText = 'mΩ';
    
            if abs(valueShow) ~= 0 && abs(valueShow) < 0.01
                valueText = sprintf('%.6e', valueShow);
            else
                valueText = sprintf('%.6g', valueShow);
            end
        end
    end
    
    function [valueText, unitText] = formatOhmValue(valueOhm)
        % Internal processing note.
        [valueText, unitText] = formatOhmByMilliThreshold(valueOhm);
    end


    function [scale, unitName] = chooseFrequencyDisplayUnit(freq_Hz)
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

    function [scale, unitName] = chooseImpedanceDisplayUnit(values, baseUnit)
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

    function updatePlots(varargin)
        cla(app.axWake);
        cla(app.axImp);

        plotWake();
        plotImpedance();
    end


    function plotImpedance()
        if isempty(app.data)
            return;
        end

        % Show selected/ignored peak markers on the merged PSO Fitting page.
        showPeakMarkers = any(strcmp(string(app.currentPage), ["PSO Fitting", "Fit Range", "PSO Settings"]));

        % Frequency is displayed in GHz.  The impedance amplitude is scaled
        % automatically using the same rule as the saved impedance figure.
        fShow = app.data.impedanceRaw.f_Hz / 1e9;
        Zraw = app.data.impedanceRaw.value;

        comp = getImpedanceComponent();
        ZfitRaw = [];
        fFitShow = [];
        if ~isempty(app.result)
            switch comp
                case 'Real'
                    ZfitRaw = real(app.result.impedanceFitComplex);
                case "Abs"
                    ZfitRaw = abs(app.result.impedanceFitComplex);
                otherwise
                    ZfitRaw = app.result.impedanceFitAbs;
            end
            fFitShow = app.result.impedance_f_Hz / 1e9;
        end

        isTrans = strcmpi(directionValue(), 'transverse');
        [scaleFactor, ~, unitLatex] = chooseImpedanceExportUnit([Zraw(:); ZfitRaw(:)], isTrans);
        Z = Zraw ./ scaleFactor;
        ZfitShow = ZfitRaw ./ scaleFactor;

        xLimitData = fShow(:);
        yLimitData = Z(:);

        plot(app.axImp, fShow, Z, ...
            'LineWidth', 1.1, ...
            'DisplayName', 'Initial data');
        hold(app.axImp, 'on');

        % Mark selected peaks on the impedance plot and label them with PeakID.
        if showPeakMarkers && ~isempty(app.peakInfo) && ~isempty(app.peakInfo.id)
            fp = app.peakInfo.frequency_Hz / 1e9;
            zp = app.peakInfo.value ./ scaleFactor;
            useMask = logical(app.peakInfo.use);

            if any(useMask)
                scatter(app.axImp, fp(useMask), zp(useMask), ...
                    58, 'o', ...
                    'filled', ...
                    'DisplayName', 'Selected peaks');
            end

            if any(~useMask)
                scatter(app.axImp, fp(~useMask), zp(~useMask), ...
                    62, 'x', ...
                    'LineWidth', 1.6, ...
                    'DisplayName', 'Ignored peaks');
            end

            for k = 1:numel(fp)
                text(app.axImp, fp(k), zp(k), sprintf(' %d', app.peakInfo.id(k)), ...
                    'FontSize', 16, ...
                    'VerticalAlignment', 'bottom', ...
                    'FontName', 'Times New Roman');
            end

            xLimitData = [xLimitData; fp(:)];
            yLimitData = [yLimitData; zp(:)];
        end

        if ~isempty(app.result)
            plot(app.axImp, fFitShow, ZfitShow, ...
                '--', ...
                'LineWidth', 1.3, ...
                'DisplayName', 'PSO fitting');
            xLimitData = [xLimitData; fFitShow(:)];
            yLimitData = [yLimitData; ZfitShow(:)];
        end

        set(app.axImp, 'FontName', 'Times New Roman');

        xlabel(app.axImp, 'Frequency [GHz]', ...
            'FontName', 'Times New Roman');

        ylabel(app.axImp, getImpedanceYLabel(unitLatex), ...
            'Interpreter', 'latex', ...
            'FontName', 'Times New Roman', ...
            'FontSize', 16);

        title(app.axImp, '', ...
            'FontName', 'Times New Roman');

        grid(app.axImp, 'on');
        legend(app.axImp, 'Location', 'best', ...
            'FontName', 'Times New Roman');

        applyNiceAxesLimits(app.axImp, xLimitData, yLimitData);

        hold(app.axImp, 'off');
        setAxisFont16(app.axImp);
    end


    function comp = getImpedanceComponent()
        if isfield(app, 'ddImpComponent') && isvalid(app.ddImpComponent)
            comp = string(app.ddImpComponent.Value);
        elseif ~isempty(app.data) && isfield(app.data, 'impedanceRaw') && isfield(app.data.impedanceRaw, 'component')
            comp = string(app.data.impedanceRaw.component);
        else
            comp = 'Real';
        end
    end

    function labelText = getImpedanceYLabel(unitLatex)
        if nargin < 1 || isempty(unitLatex)
            unitLatex = '\Omega';
        end

        comp = string(getImpedanceComponent());

        if strcmpi(directionValue(), 'transverse')
            dirSub = '\perp';
        else
            dirSub = '\parallel';
        end

        if any(strcmpi(comp, ["Real", "ReZ"]))
            labelText = ['$\mathrm{Re}\,Z_{' dirSub '}\,[' unitLatex ']$'];
        elseif any(strcmpi(comp, ["Abs", "Magnitude", "Absolute"]))
            labelText = ['$\mathrm{Abs}\,Z_{' dirSub '}\,[' unitLatex ']$'];
        else
            labelText = ['$Z_{' dirSub '}\,[' unitLatex ']$'];
        end
    end


    function plotWake()
        if isempty(app.data)
            return;
        end
    
        % Internal processing note.
        sShow = app.data.wakeRaw.s_m;
        W = app.data.wakeRaw.value;
    
        plot(app.axWake, sShow, W, ...
            'LineWidth', 1.0, ...
            'DisplayName', 'Initial data');
        hold(app.axWake, 'on');
    
        % Internal processing note.
        if ~isempty(app.fitData)
            drawFitRangeBox(1);  % Internal processing note.
        end
    
        % Internal processing note.
        if ~isempty(app.result)
            plot(app.axWake, app.result.fit_s_m, app.result.wakeFit, ...
                '--', ...
                'LineWidth', 1.4, ...
                'DisplayName', 'PSO fitting');
        end
    
        set(app.axWake, 'FontName', 'Times New Roman');
    
        xlabel(app.axWake, 's [m]', ...
            'FontName', 'Times New Roman');
    
        if strcmpi(directionValue(), 'transverse')
            ylabel(app.axWake, 'Wake potential [V/pC/m]', ...
                'FontName', 'Times New Roman');
        else
            ylabel(app.axWake, 'Wake potential [V/pC]', ...
                'FontName', 'Times New Roman');
        end
    
        title(app.axWake, '', ...
            'FontName', 'Times New Roman');
    
        grid(app.axWake, 'on');
        legend(app.axWake, 'Location', 'best', ...
            'FontName', 'Times New Roman');
    
        applyNiceAxesLimits(app.axWake, sShow, W);
    
        hold(app.axWake, 'off');
        setAxisFont16(app.axWake);
    end

    function plotCurrentWakeFit(currentWakeFit)
        if isempty(app.data) || isempty(app.fitData)
            return;
        end

        % Keep only the latest temporary curve during PSO iteration.
        % This avoids accumulating one line object per iteration and reduces memory/graphics overhead.
        try
            if isfield(app, 'hCurrentBestWakeFit') && ~isempty(app.hCurrentBestWakeFit) && isvalid(app.hCurrentBestWakeFit)
                delete(app.hCurrentBestWakeFit);
            end
        catch
        end

        hold(app.axWake, 'on');
        app.hCurrentBestWakeFit = plot(app.axWake, app.fitData.s_m, currentWakeFit, ...
            ':', ...
            'LineWidth', 1.4, ...
            'DisplayName', 'Current best fit');

        legend(app.axWake, 'Location', 'best', ...
            'FontName', 'Times New Roman');

        hold(app.axWake, 'off');
        setAxisFont16(app.axWake);
    end


    function drawFitRangeBox(scale)
        % Internal processing note.
        % Internal processing note.

        if isempty(app.fitData) || isempty(app.fitData.wp)
            return;
        end

        x1 = app.fitData.start_m / scale;
        x2 = app.fitData.end_m / scale;

        yMax = max(abs(app.fitData.wp(:)));
        if isempty(yMax) || ~isfinite(yMax) || yMax <= 0
            yMax = 1;
        end

        rectangle(app.axWake, ...
            'Position', [x1, -yMax, x2-x1, 2*yMax], ...
            'EdgeColor', [0.85 0.1 0.1], ...
            'LineWidth', 1.6, ...
            'LineStyle', '--');
    end
    function useCol = getUseColumnFromPeakTable(d)
        if istable(d)
            firstCol = d{:,1};
        elseif iscell(d)
            firstCol = zeros(size(d,1),1);
            for ii = 1:size(d,1)
                firstCol(ii) = toDouble(d{ii,1});
            end
        elseif isnumeric(d) || islogical(d)
            firstCol = d(:,1);
        else
            firstCol = str2double(string(d(:,1)));
        end

        if numel(firstCol) ~= numel(app.peakInfo.id)
            error('The peak-table row count does not match the detected peaks. Please detect peaks again.');
        end
        useCol = logical(firstCol(:));
    end

    function val = toDouble(x)
        if isnumeric(x) || islogical(x)
            val = double(x);
        else
            txt = strtrim(string(x));
            if strcmpi(txt, "true") || strcmpi(txt, "use") || strcmpi(txt, "yes")
                val = 1;
            elseif strcmpi(txt, "false") || strcmpi(txt, "ignored") || strcmpi(txt, "ignore") || strcmpi(txt, "no")
                val = 0;
            else
                val = str2double(txt);
            end
        end

        if isempty(val) || any(isnan(val(:)))
            error('The table contains a value that cannot be converted to a number: %s', string(x));
        end
    end

% Internal processing note.
    function updateDefaultResultPath()
        if strlength(string(app.edWakeFile.Value)) == 0
            return;
        end
        folder = getResultFolder();
        app.currentSaveFolder = folder;
        app.lblResultPath.Text = ['Result path: ' folder];
    end

    function folder = getResultFolder()
        wakeFile = app.edWakeFile.Value;
        if isempty(wakeFile)
            folder = '';
            return;
        end
        [p,n,~] = fileparts(wakeFile);
        suffix = strtrim(app.edSuffix.Value);
        if isempty(suffix); suffix = 'PSO_Fitting_Results'; end
        folder = fullfile(p, [n '_' suffix]);
    end

    function tryLoadExistingResult()
        if app.forceRerun; return; end
        folder = getResultFolder();
        if exist(folder,'dir') && isfile(fullfile(folder,'config.mat'))
            [res, ~, ok, msg] = loadPSOResults(folder);
            if ok
                app.result = res;
                updateResultsTable();
                updateStatus(['Existing results detected and loaded: ' folder]);
                logOperation(['Existing results detected and loaded: ' folder]);
            else
                updateStatus(['Result folder detected, but loading failed: ' msg]);
                logOperation(['Result folder detected, but loading failed: ' msg]);
            end
        end
    end

    function saveCurrentFigures(folder)
        exportStyledWakeFigure(fullfile(folder, 'wake_fit.png'));
        exportStyledImpedanceFigure(fullfile(folder, 'impedance_fit.png'));
    
        % Internal processing note.
        % exportStyledWakeFigure(fullfile(folder, 'wake_fit.pdf'));
        % exportStyledImpedanceFigure(fullfile(folder, 'impedance_fit.pdf'));
    end


    function exportStyledWakeFigure(outFile)
        if isempty(app.result)
            return;
        end
    
        hInit = findNamedLine(app.axWake, 'Initial data');
        hFit  = findNamedLine(app.axWake, 'PSO fitting');
    
        if isempty(hInit) || isempty(hFit)
            return;
        end
    
        xInit = hInit.XData(:);
        yInit = hInit.YData(:);
        xFit  = hFit.XData(:);
        yFit  = hFit.YData(:);
    
        fitMin = app.result.fit_s_m(1);
        fitMax = app.result.fit_s_m(end);
    
        maskInit = isfinite(xInit) & isfinite(yInit) & xInit >= fitMin & xInit <= fitMax;
        maskFit  = isfinite(xFit)  & isfinite(yFit)  & xFit  >= fitMin & xFit  <= fitMax;
    
        xInit = xInit(maskInit);
        yInit = yInit(maskInit);
        xFit  = xFit(maskFit);
        yFit  = yFit(maskFit);
    
        fig = figure( ...
            'Color', 'w', ...
            'Units', 'centimeters', ...
            'Position', [3 3 16 10], ...
            'Visible', 'off');
    
        ax = axes(fig);
        hold(ax, 'on');
    
        plot(ax, xInit, yInit, ...
            'Color', [0 0.4470 0.7410], ...
            'LineWidth', 1.8, ...
            'DisplayName', 'Initial data');
    
        plot(ax, xFit, yFit, ...
            '--', ...
            'Color', [0.8500 0.3250 0.0980], ...
            'LineWidth', 1.8, ...
            'DisplayName', 'PSO fitting');
    
        setPaperStyleAxes(ax);
    
        xlabel(ax, 's [m]', ...
            'FontName', 'Times New Roman', ...
            'FontSize', 16);
    
        ylabel(ax, getWakeExportYLabel(), ...
            'FontName', 'Times New Roman', ...
            'FontSize', 16, ...
            'Interpreter', 'none');
    
        xlim(ax, [fitMin, fitMax]);
    
        yAll = [yInit(:); yFit(:)];
        yAll = yAll(isfinite(yAll));
        if ~isempty(yAll)
            yMin = min(yAll);
            yMax = max(yAll);
            if yMax > yMin
                pad = 0.08 * (yMax - yMin);
                ylim(ax, [yMin - pad, yMax + pad]);
            end
        end
    
        lgd = legend(ax, 'show', 'Location', 'northeast');
        lgd.FontName = 'Times New Roman';
        lgd.FontSize = 16;
        lgd.Box = 'on';
    
        exportByExtension(fig, outFile);
        close(fig);
    end
    
    
    function exportStyledImpedanceFigure(outFile)
    if isempty(app.result) || isempty(app.data)
        return;
    end

    % Use the original, unscaled impedance arrays for saving. The GUI axes
    % may already be displayed in kΩ/MΩ; reusing the axes data here would
    % apply the scale a second time and could produce a wrong unit label.
    xInit = app.data.impedanceRaw.f_Hz(:) ./ 1e9;
    yInit = app.data.impedanceRaw.value(:);

    xFit = app.result.impedance_f_Hz(:) ./ 1e9;
    comp = getImpedanceComponent();

    if any(strcmpi(string(comp), ["Real", "ReZ"]))
        yFit = real(app.result.impedanceFitComplex(:));
    elseif any(strcmpi(string(comp), ["Abs", "Magnitude", "Absolute"]))
        yFit = abs(app.result.impedanceFitComplex(:));
    else
        yFit = app.result.impedanceFitAbs(:);
    end

    validInit = isfinite(xInit) & isfinite(yInit);
    validFit  = isfinite(xFit)  & isfinite(yFit);

    xInit = xInit(validInit);
    yInit = yInit(validInit);
    xFit  = xFit(validFit);
    yFit  = yFit(validFit);

    % ------------------------------------------------------------
    % Use the user-defined frequency range on the PSO Fitting page.
    % For example, if the impedance data cover 0--2 GHz but the user
    % sets Frequency Min/Max to 0--1 GHz, the saved impedance figure
    % will only contain 0--1 GHz.
    % ------------------------------------------------------------
    try
        ps = collectPeakSettings();
        freqMin_GHz = ps.freqMin_Hz / 1e9;
        freqMax_GHz = ps.freqMax_Hz / 1e9;
    catch
        freqMin_GHz = -inf;
        freqMax_GHz = inf;
    end

    xAllBeforeCrop = [xInit(:); xFit(:)];
    xAllBeforeCrop = xAllBeforeCrop(isfinite(xAllBeforeCrop));

    if isempty(xAllBeforeCrop)
        return;
    end

    if ~isfinite(freqMin_GHz)
        freqMin_GHz = min(xAllBeforeCrop);
    end
    if ~isfinite(freqMax_GHz)
        freqMax_GHz = max(xAllBeforeCrop);
    end

    if freqMax_GHz <= freqMin_GHz
        freqMin_GHz = min(xAllBeforeCrop);
        freqMax_GHz = max(xAllBeforeCrop);
    end

    rangeMaskInit = xInit >= freqMin_GHz & xInit <= freqMax_GHz;
    rangeMaskFit  = xFit  >= freqMin_GHz & xFit  <= freqMax_GHz;

    xInit = xInit(rangeMaskInit);
    yInit = yInit(rangeMaskInit);
    xFit  = xFit(rangeMaskFit);
    yFit  = yFit(rangeMaskFit);

    if isempty(xInit) && isempty(xFit)
        return;
    end

    isTrans = strcmpi(directionValue(), 'transverse');

    % Choose the display unit after frequency cropping, so the saved
    % figure unit is determined by the plotted range only.
    [scaleFactor, ~, unitLatex] = chooseImpedanceExportUnit([yInit; yFit], isTrans);

    yInitScaled = yInit ./ scaleFactor;
    yFitScaled  = yFit  ./ scaleFactor;

    fig = figure( ...
        'Color', 'w', ...
        'Units', 'centimeters', ...
        'Position', [3 3 16 10], ...
        'Visible', 'off');

    ax = axes(fig);
    hold(ax, 'on');

    if ~isempty(xInit)
        plot(ax, xInit, yInitScaled, ...
            'Color', [0 0.4470 0.7410], ...
            'LineWidth', 1.8, ...
            'DisplayName', 'Initial data');
    end

    if ~isempty(xFit)
        plot(ax, xFit, yFitScaled, ...
            '--', ...
            'Color', [0.8500 0.3250 0.0980], ...
            'LineWidth', 1.8, ...
            'DisplayName', 'PSO fitting');
    end

    setPaperStyleAxes(ax);

    xlabel(ax, 'Frequency [GHz]', ...
        'FontName', 'Times New Roman', ...
        'FontSize', 16);

    ylabel(ax, buildImpedanceExportLabel(unitLatex, isTrans, getImpedanceComponent()), ...
        'FontName', 'Times New Roman', ...
        'FontSize', 16, ...
        'Interpreter', 'latex');

    xlim(ax, [freqMin_GHz, freqMax_GHz]);

    yAll = [yInitScaled(:); yFitScaled(:)];
    yAll = yAll(isfinite(yAll));

    if ~isempty(yAll)
        yMin = min(yAll);
        yMax = max(yAll);

        if yMax > yMin
            pad = 0.08 * (yMax - yMin);
            ylim(ax, [yMin - pad, yMax + pad]);
        else
            ylim(ax, [yMin - 1, yMax + 1]);
        end
    end

    lgd = legend(ax, 'show', 'Location', 'northeast');
    lgd.FontName = 'Times New Roman';
    lgd.FontSize = 16;
    lgd.Box = 'on';

    exportByExtension(fig, outFile);
    close(fig);
    end



    function setPaperStyleAxes(ax)
        set(ax, ...
            'FontName', 'Times New Roman', ...
            'FontSize', 16, ...
            'LineWidth', 1.2, ...
            'Box', 'on', ...
            'TickDir', 'in', ...
            'TickLength', [0.015 0.015], ...
            'XMinorTick', 'off', ...
            'YMinorTick', 'off');
    
        grid(ax, 'off');
    end
    
    
    function h = findNamedLine(ax, targetName)
        h = [];
        allLines = findobj(ax, 'Type', 'Line');
        for k = 1:numel(allLines)
            try
                dn = string(allLines(k).DisplayName);
                if strcmpi(strtrim(dn), targetName)
                    h = allLines(k);
                    return;
                end
            catch
            end
        end
    end
    
    
    function labelText = getWakeExportYLabel()
        if strcmpi(directionValue(), 'transverse')
            labelText = 'Wake potential [V/pC/m]';
        else
            labelText = 'Wake potential [V/pC]';
        end
    end
    
    
    function [scaleFactor, unitPlain, unitLatex] = chooseImpedanceExportUnit(yData, isTrans)
        yData = yData(isfinite(yData));
        if isempty(yData)
            yMaxAbs = 1;
        else
            yMaxAbs = max(abs(yData));
            if yMaxAbs == 0
                yMaxAbs = 1;
            end
        end
    
        if yMaxAbs >= 1e6
            scaleFactor = 1e6;
            prefixPlain = 'M';
            prefixLatex = '\mathrm{M}';
        elseif yMaxAbs >= 1e3
            scaleFactor = 1e3;
            prefixPlain = 'k';
            prefixLatex = '\mathrm{k}';
        else
            scaleFactor = 1;
            prefixPlain = '';
            prefixLatex = '';
        end
    
        if isTrans
            unitPlain = [prefixPlain 'Ω/m'];
            if isempty(prefixLatex)
                unitLatex = '\Omega/\mathrm{m}';
            else
                unitLatex = [prefixLatex '\Omega/\mathrm{m}'];
            end
        else
            unitPlain = [prefixPlain 'Ω'];
            if isempty(prefixLatex)
                unitLatex = '\Omega';
            else
                unitLatex = [prefixLatex '\Omega'];
            end
        end
    end
    
    
    function labelText = buildImpedanceExportLabel(unitLatex, isTrans, comp)
        if isTrans
            dirSub = '\perp';
        else
            dirSub = '\parallel';
        end

        if any(strcmpi(string(comp), ["Abs", "Magnitude", "Absolute"]))
            labelText = ['$\mathrm{Abs}\,Z_{' dirSub '}\,[' unitLatex ']$'];
        else
            labelText = ['$\mathrm{Re}\,Z_{' dirSub '}\,[' unitLatex ']$'];
        end
    end
    
    
    function exportByExtension(fig, outFile)
        [~,~,ext] = fileparts(outFile);
        ext = lower(ext);
    
        switch ext
            case '.pdf'
                exportgraphics(fig, outFile, ...
                    'ContentType', 'vector', ...
                    'BackgroundColor', 'white');
            case '.png'
                exportgraphics(fig, outFile, ...
                    'Resolution', 600, ...
                    'BackgroundColor', 'white');
            otherwise
                exportgraphics(fig, outFile, ...
                    'Resolution', 600, ...
                    'BackgroundColor', 'white');
        end
    end


    function decorateFileBox(ctrl)
        % Apply a consistent style to file-path edit fields.
        % Some MATLAB versions do not support border-color properties for
        % uieditfield, so every property assignment is guarded.
        try
            if isprop(ctrl, 'FontName')
                ctrl.FontName = 'Times New Roman';
            end
        catch
        end

        try
            if isprop(ctrl, 'FontSize')
                ctrl.FontSize = 20;
            end
        catch
        end

        try
            if isprop(ctrl, 'FontWeight')
                ctrl.FontWeight = 'normal';
            end
        catch
        end

        try
            if isprop(ctrl, 'FontColor')
                ctrl.FontColor = [0 0 0];
            end
        catch
        end

        try
            if isprop(ctrl, 'BackgroundColor')
                ctrl.BackgroundColor = [1 1 1];
            end
        catch
        end
    end

    function applyUIFont16(rootObj)
        % Apply Times New Roman, 20 pt to all normal GUI components that support fonts.
    
        objs = findall(rootObj);
    
        for k = 1:numel(objs)
            obj = objs(k);
    
            try
                if isprop(obj, 'FontName')
                    obj.FontName = 'Times New Roman';
                end
            catch
            end
    
            try
                if isprop(obj, 'FontSize')
                    obj.FontSize = 20;
                end
            catch
            end
        end
    end

    function setAxisFont16(ax)
        ax.FontName = 'Times New Roman';
        ax.FontSize = 16;
    
        if isprop(ax, 'TickDir')
            ax.TickDir = 'in';
        end
    
        ax.XLabel.FontName = 'Times New Roman';
        ax.XLabel.FontSize = 16;
    
        ax.YLabel.FontName = 'Times New Roman';
        ax.YLabel.FontSize = 16;
    
        ax.Title.FontName = 'Times New Roman';
        ax.Title.FontSize = 16;
    
        if ~isempty(ax.Legend) && isvalid(ax.Legend)
            ax.Legend.FontName = 'Times New Roman';
            ax.Legend.FontSize = 16;
        end
    end
    function fig = copyUIAxesToFigure(ax, figName)
        fig = figure( ...
            'Name', figName, ...
            'Color', 'w', ...
            'Units', 'centimeters', ...
            'Position', [3 3 18 12], ...
            'Visible', 'off');
    
        newAx = axes(fig);
        hold(newAx, 'on');
    
        kids = flipud(allchild(ax));
        for k = 1:numel(kids)
            try
                newObj = copyobj(kids(k), newAx);
    
                if isprop(newObj, 'LineWidth')
                    newObj.LineWidth = 1.5;
                end
                if isprop(newObj, 'MarkerSize')
                    newObj.MarkerSize = 6;
                end
                if isprop(newObj, 'FontName')
                    newObj.FontName = 'Times New Roman';
                end
                if isprop(newObj, 'FontSize')
                    newObj.FontSize = 16;
                end
                if isprop(newObj, 'Interpreter')
                    newObj.Interpreter = 'latex';
                end
            catch
            end
        end
    
        title(newAx, ax.Title.String, ...
            'FontName', 'Times New Roman', ...
            'FontSize', 16, ...
            'FontWeight', 'normal', ...
            'Interpreter', 'none');
    
        xlabel(newAx, ax.XLabel.String, ...
            'FontName', 'Times New Roman', ...
            'FontSize', 16, ...
            'Interpreter', 'none');
    
        ylabel(newAx, ax.YLabel.String, ...
            'FontName', 'Times New Roman', ...
            'FontSize', 16, ...
            'Interpreter', ax.YLabel.Interpreter);
    
        set(newAx, ...
            'FontName', 'Times New Roman', ...
            'FontSize', 16, ...
            'LineWidth', 1.2, ...
            'Box', 'on', ...
            'TickDir', 'in');
    
        grid(newAx, 'off');
    
        try
            xlim(newAx, ax.XLim);
            ylim(newAx, ax.YLim);
        catch
        end
    
        try
            lgd = legend(newAx, 'show', 'Location', 'best');
            lgd.FontName = 'Times New Roman';
            lgd.FontSize = 16;
            lgd.Box = 'off';
            lgd.Interpreter = 'none';
        catch
        end
    
        hold(newAx, 'off');
        drawnow;
    end

    function txt = plainTextLabel(txt)
        if iscell(txt)
            txt = strjoin(string(txt), ' ');
        else
            txt = string(txt);
        end
    
        txt = replace(txt, "\\parallel", "∥");
        txt = replace(txt, "\parallel", "∥");
        txt = replace(txt, "\\perp", "⊥");
        txt = replace(txt, "\perp", "⊥");
        txt = replace(txt, "\\Omega", "Ω");
        txt = replace(txt, "\Omega", "Ω");
    
        txt = replace(txt, "$", "");
        txt = replace(txt, "\mathrm", "");
        txt = replace(txt, "{", "");
        txt = replace(txt, "}", "");
        txt = replace(txt, "~", " ");
        txt = replace(txt, "_", "");
    
        txt = char(txt);
    end

% Internal processing note.
    function v = parseNumericField(ctrl, fieldName)
        txt = strtrim(string(ctrl.Value));
        if strlength(txt) == 0
            error('%s cannot be empty.', fieldName);
        end
        v = str2double(txt);
        if isnan(v) || ~isfinite(v)
            error('%s must be a finite numeric value.', fieldName);
        end
    end

    function v = parseIntegerField(ctrl, fieldName)
        v = parseNumericField(ctrl, fieldName);
        if abs(v - round(v)) > eps(max(1, abs(v)))
            error('%s must be an integer.', fieldName);
        end
        v = round(v);
    end

    function v = parseInfText(txt, fieldName)
        if isnumeric(txt)
            v = txt; return;
        end
        txt = strtrim(string(txt));
        if strlength(txt) == 0
            error('%s cannot be empty. Enter Inf for no limit.', fieldName);
        end
        if any(strcmpi(txt, ["Inf","Infinity","∞","Max"]))
            v = Inf;
        else
            v = str2double(txt);
            if isnan(v)
                error('%s cannot be parsed as a numeric value: %s', fieldName, txt);
            end
        end
    end

    function lbl = placeLabel(parent, textValue, row, col)
        lbl = uilabel(parent, 'Text', textValue);
        lbl.Layout.Row = row;
        lbl.Layout.Column = col;
    end

    function updateStatus(msg)
        app.lblStatus.Text = msg;
        drawnow limitrate;
    end
    
    function updateFitRangeFromWakeData()
        if isempty(app.data) || ~isfield(app.data, 'wakeRaw')
            return;
        end
    
        s_m = app.data.wakeRaw.s_m;
        s_m = s_m(isfinite(s_m));
    
        if isempty(s_m)
            return;
        end
    
        % Internal processing note.
        app.ddFitUnit.Value = 'm';
    
        % Internal processing note.
        app.edFitStart.Value = '0';
    
        % Internal processing note.
        app.edFitEnd.Value = sprintf('%.2f', max(s_m));
    end

    function updateAmaxFromWakeData()
        if isempty(app.data) || ~isfield(app.data, 'wakeRaw')
            return;
        end
    
        % Prefer the currently applied fitting data.
        % This makes A_max follow the selected wake fitting range.
        if ~isempty(app.fitData) && isfield(app.fitData, 'wp') && ~isempty(app.fitData.wp)
            W = app.fitData.wp(:);
        else
            % If the fitting range has not been applied yet, estimate A_max
            % from the current Fit Start / Fit End boxes.
            s_m = app.data.wakeRaw.s_m(:);
            Wraw = app.data.wakeRaw.value(:);
    
            try
                fs = collectFitSettings();
                fitStart_m = fs.start * unitScaleLength(fs.unit);
                fitEnd_m   = fs.end   * unitScaleLength(fs.unit);
    
                mask = isfinite(s_m) & isfinite(Wraw) & ...
                       s_m >= fitStart_m & s_m <= fitEnd_m;
    
                W = Wraw(mask);
            catch
                W = Wraw(isfinite(Wraw));
            end
        end
    
        W = W(isfinite(W));
    
        if isempty(W)
            return;
        end
    
        Amax = max(abs(W));
    
        if isempty(Amax) || ~isfinite(Amax) || Amax <= 0
            return;
        end
    
        app.edAmax.Value = formatAutoAmax(Amax);
    end
    
    function txt = formatAutoAmax(x)
        % Internal processing note.
        % Internal processing note.
        % Internal processing note.
        % Internal processing note.
    
        if x < 0.01
            txt = sprintf('%.2e', x);
        elseif x < 10
            txt = sprintf('%.2f', x);
        else
            txt = sprintf('%.1f', x);
        end
    end
    
    function updatePeakFrequencyRangeFromData()
        if isempty(app.data) || ~isfield(app.data, 'impedanceRaw')
            return;
        end
    
        f_Hz = app.data.impedanceRaw.f_Hz;
        f_Hz = f_Hz(isfinite(f_Hz));
    
        if isempty(f_Hz)
            return;
        end
    
        % Internal processing note.
        app.ddPeakFreqUnit.Value = 'GHz';
        app.edPeakFreqMin.Value = sprintf('%.2f', min(f_Hz) / 1e9);
        app.edPeakFreqMax.Value = sprintf('%.2f', max(f_Hz) / 1e9);
    end

    function applyNiceAxesLimits(ax, x, y)
        x = x(:); y = y(:);
        mask = isfinite(x) & isfinite(y);
        x = x(mask); y = y(mask);
        if numel(x) < 2 || isempty(y)
            return;
        end

        xmin = min(x); xmax = max(x);
        ymin = min(y); ymax = max(y);

        if xmin == xmax
            dx = max(abs(xmin)*0.05, 1);
            xmin = xmin - dx;
            xmax = xmax + dx;
        else
            dx = 0.025 * (xmax - xmin);
            xmin = xmin - dx;
            xmax = xmax + dx;
        end

        if ymin == ymax
            dy = max(abs(ymin)*0.08, 1);
            ymin = ymin - dy;
            ymax = ymax + dy;
        else
            dy = 0.08 * (ymax - ymin);
            ymin = ymin - dy;
            ymax = ymax + dy;
        end

        if contains(lower(ax.XLabel.String), 'frequency')
            xmin = max(0, xmin);
        end
        
        xlim(ax, [xmin xmax]);
        ylim(ax, [ymin ymax]);
        ax.XAxis.Exponent = 0;
        ax.YAxis.Exponent = 0;
        ax.TickDir = 'in';
        ax.Box = 'on';
        try
            ax.XMinorGrid = 'on';
            ax.YMinorGrid = 'on';
        catch
        end
    end

    function showError(ME)
        if ~isempty(ME.stack)
            loc = sprintf('%s line %d', ME.stack(1).name, ME.stack(1).line);
            msg = sprintf('%s\n\nLocation: %s', ME.message, loc);
        else
            msg = ME.message;
        end
    
        showEnglishOKMessage(msg, 'Error');
        updateStatus(['Error: ' ME.message]);
        logOperation(['Error: ' msg]);
    end

    function showEnglishOKMessage(messageText, titleText)
        % Modal message dialog with an English OK button, independent of OS locale.
        d = uifigure('Name', titleText, ...
            'Position', [520 320 520 360], ...
            'WindowStyle', 'modal', ...
            'Resize', 'off');
        dg = uigridlayout(d, [2 1]);
        dg.RowHeight = {'1x', 46};
        dg.ColumnWidth = {'1x'};
        dg.Padding = [16 14 16 14];
        dg.RowSpacing = 10;

        ta = uitextarea(dg, ...
            'Value', splitlines(string(messageText)), ...
            'Editable', 'off', ...
            'FontName', 'Times New Roman', ...
            'FontSize', 16);
        ta.Layout.Row = 1;
        ta.Layout.Column = 1;

        btn = uibutton(dg, ...
            'Text', 'OK', ...
            'FontName', 'Times New Roman', ...
            'FontSize', 16, ...
            'FontWeight', 'bold', ...
            'ButtonPushedFcn', @(~,~) close(d));
        btn.Layout.Row = 2;
        btn.Layout.Column = 1;
    end

    function showAutoMessage(messageText, titleText, seconds)
        % Internal processing note.
        % Internal processing note.
    
        if nargin < 3 || isempty(seconds)
            seconds = 30;
        end
    
        try
            parentPos = app.fig.Position;
    
            w = 620;
            h = 260;
            x = parentPos(1) + (parentPos(3)-w)/2;
            y = parentPos(2) + (parentPos(4)-h)/2;
    
            dlg = uifigure( ...
                'Name', titleText, ...
                'Position', [x y w h], ...
                'Resize', 'off');
    
            grid = uigridlayout(dlg, [2 1]);
            grid.RowHeight = {'1x', 38};
            grid.ColumnWidth = {'1x'};
            grid.Padding = [14 12 14 12];
            grid.RowSpacing = 10;
    
            txt = uitextarea(grid, ...
                'Value', splitlines(string(messageText)), ...
                'Editable', 'off', ...
                'FontSize', 13);
            txt.Layout.Row = 1;
            txt.Layout.Column = 1;
    
            btn = uibutton(grid, ...
                'Text', 'OK', ...
                'ButtonPushedFcn', @(~,~) closeAutoDialog(dlg, []));
            btn.Layout.Row = 2;
            btn.Layout.Column = 1;
    
            t = timer( ...
                'ExecutionMode', 'singleShot', ...
                'StartDelay', seconds, ...
                'TimerFcn', @(~,~) closeAutoDialog(dlg, []));
    
            dlg.CloseRequestFcn = @(~,~) closeAutoDialog(dlg, t);
    
            start(t);
    
        catch ME
            warning(ME.identifier, 'Failed to create the unit-processing message window: %s', ME.message);
        end
    end
    
    function closeAutoDialog(dlg, t)
        try
            if ~isempty(t) && isvalid(t)
                stop(t);
                delete(t);
            end
        catch
        end
    
        try
            if ~isempty(dlg) && isvalid(dlg)
                delete(dlg);
            end
        catch
        end
    end
    
    function bringAppToFront()
        % Internal processing note.
        try
            if isvalid(app.fig)
                app.fig.Visible = 'on';
    
                try
                    app.fig.WindowState = 'normal';
                catch
                    % Internal processing note.
                end
    
                figure(app.fig);
                drawnow;
                pause(0.05);
                figure(app.fig);
                drawnow;
            end
        catch
        end
    end
    
    function prefs = loadUserPrefs()
        prefs = struct('lastWakeFolder', rootDir, 'lastImpedanceFolder', rootDir);
        prefFile = fullfile(rootDir, 'core', 'PSOFittingGUI_userpref.mat');
        if isfile(prefFile)
            try
                S = load(prefFile);
                if isfield(S, 'prefs')
                    prefs = S.prefs;
                end
            catch
            end
        end
        if ~isfield(prefs, 'lastWakeFolder') || ~isfolder(prefs.lastWakeFolder)
            prefs.lastWakeFolder = rootDir;
        end
        if ~isfield(prefs, 'lastImpedanceFolder') || ~isfolder(prefs.lastImpedanceFolder)
            prefs.lastImpedanceFolder = rootDir;
        end
    end

    function saveUserPrefs()
        prefs = app.userPref; %#ok<NASGU>
        try
            prefFolder = fileparts(app.userPrefFile);
            if ~exist(prefFolder, 'dir')
                mkdir(prefFolder);
            end
            save(app.userPrefFile, 'prefs');
        catch ME
            warning(ME.identifier,'Failed to save GUI history folders: %s', ME.message);
        end
    end

    function folder = getStartFolder(kind)
        switch lower(kind)
            case 'wake'
                folder = app.userPref.lastWakeFolder;
            case 'impedance'
                folder = app.userPref.lastImpedanceFolder;
            otherwise
                folder = rootDir;
        end
        if ~isfolder(folder)
            folder = rootDir;
        end
    end
    
    function folder = getImpedanceStartFolder()
    % Internal processing note.
        wakeFile = strtrim(string(app.edWakeFile.Value));
        if strlength(wakeFile) > 0
            [wakeFolder,~,~] = fileparts(char(wakeFile));
            if isfolder(wakeFolder)
                folder = wakeFolder;
                return;
            end
        end
    
        % Internal processing note.
        folder = getStartFolder('impedance');
    
        % Internal processing note.
        if ~isfolder(folder)
            folder = rootDir;
        end
    end

    function logOperation(action)
        try
            if ~isfield(app, 'edWakeFile') || isempty(app.edWakeFile.Value)
                return;
            end
            folder = getResultFolder();
            if isempty(folder)
                return;
            end
            if ~exist(folder, 'dir')
                mkdir(folder);
            end
            logFile = fullfile(folder, 'operation_log.txt');
            fid = fopen(logFile, 'a');
            if fid < 0
                return;
            end
            fprintf(fid, '%s\t%s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'), char(string(action)));
            fclose(fid);
        catch
        end
    end
    
    function closeApp()
        app.stopRequested = true;
        logOperation('Closed GUI');
        delete(app.fig);
    end
end
