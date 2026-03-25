classdef ModifiedPermApp < matlab.apps.AppBase

    % ====================================================================
    % PUBLIC COMPONENT PROPERTIES
    % ====================================================================
    properties (Access = public)
        UIFigure                      matlab.ui.Figure

        % Left panel
        LeftPanel                     matlab.ui.container.Panel
        GraphPanel                    matlab.ui.container.Panel
        UIAxes                        matlab.ui.control.UIAxes
        ControlPanel                  matlab.ui.container.Panel
        ControlGrid                   matlab.ui.container.GridLayout
        CurrentMassLabel              matlab.ui.control.Label
        CurrentMassValue              matlab.ui.control.Label
        ElapsedLabel                  matlab.ui.control.Label
        ElapsedValue                  matlab.ui.control.Label
        RuntimeLabel                  matlab.ui.control.Label
        RuntimeField                  matlab.ui.control.NumericEditField
        RuntimeUnits                  matlab.ui.control.Label
        ExportCSVButton               matlab.ui.control.Button
        ExportMATButton               matlab.ui.control.Button
        ExportExcelButton             matlab.ui.control.Button
        ZeroButton                    matlab.ui.control.Button
        StartButton                   matlab.ui.control.Button
        StopButton                    matlab.ui.control.Button

        % Right panel — Analysis Results + Bypass Flow
        RightPanel                    matlab.ui.container.Panel
        RightGrid                     matlab.ui.container.GridLayout
        AnalysisPanel                 matlab.ui.container.Panel
        AnalysisGrid                  matlab.ui.container.GridLayout
        SlopeLabel                    matlab.ui.control.Label
        SlopeValue                    matlab.ui.control.Label
        R2Label                       matlab.ui.control.Label
        R2Value                       matlab.ui.control.Label
        kLabel                        matlab.ui.control.Label
        kValue                        matlab.ui.control.Label
        CalcPermButton                matlab.ui.control.Button
        % Bypass flow correction (lives under Analysis Results)
        BypassPanel                   matlab.ui.container.Panel
        BypassGrid                    matlab.ui.container.GridLayout
        BypassStatusLabel             matlab.ui.control.Label
        BypassSlopeLabel              matlab.ui.control.Label
        BypassSlopeValue              matlab.ui.control.Label
        RunBlankButton                matlab.ui.control.Button
        ClearBlankButton              matlab.ui.control.Button
        ViewBlankDetailsButton        matlab.ui.control.Button
        ManualBypassField             matlab.ui.control.NumericEditField
        ManualBypassButton            matlab.ui.control.Button

        % Sidebar toggle
        SidebarPanel                  matlab.ui.container.Panel
        SidebarGrid                   matlab.ui.container.GridLayout
        ToggleSidebarButton           matlab.ui.control.Button

        % Sidebar — Connection
        ConnectionPanel               matlab.ui.container.Panel
        ConnectionGrid                matlab.ui.container.GridLayout
        PortLabel                     matlab.ui.control.Label
        PortDropDown                  matlab.ui.control.DropDown
        BaudRateLabel                 matlab.ui.control.Label
        BaudRateDropDown              matlab.ui.control.DropDown
        ConnectButton                 matlab.ui.control.Button
        ConnectionStatus              matlab.ui.control.Label

        % Sidebar — Scale Calibration
        CalibrationPanel              matlab.ui.container.Panel
        CalibrationGrid               matlab.ui.container.GridLayout
        CalFactorLabel                matlab.ui.control.Label
        CalFactorField                matlab.ui.control.NumericEditField
        KnownMassLabel                matlab.ui.control.Label
        KnownMassField                matlab.ui.control.NumericEditField
        KnownMassUnits                matlab.ui.control.Label
        CalibrateButton               matlab.ui.control.Button
        TareScaleButton               matlab.ui.control.Button
        GetRawButton                  matlab.ui.control.Button
        CalibrationStatus             matlab.ui.control.Label

        % Sidebar — Constants
        ConstantsPanel                matlab.ui.container.Panel
        ConstantsGrid                 matlab.ui.container.GridLayout
        RhoLabel                      matlab.ui.control.Label
        RhoField                      matlab.ui.control.NumericEditField
        RhoUnitDropDown               matlab.ui.control.DropDown
        GLabel                        matlab.ui.control.Label
        GField                        matlab.ui.control.NumericEditField
        GUnitDropDown                 matlab.ui.control.DropDown
        % Container dims (subpanel keeps dims self-contained)
        ContDimHeaderLabel            matlab.ui.control.Label
        ContShapeDropDown             matlab.ui.control.DropDown
        ContDimUnitDropDown           matlab.ui.control.DropDown
        ContDimSubPanel               matlab.ui.container.Panel
        ContDimSubGrid                matlab.ui.container.GridLayout
        ContLenLabel                  matlab.ui.control.Label
        ContLenField                  matlab.ui.control.NumericEditField
        ContWidLabel                  matlab.ui.control.Label
        ContWidField                  matlab.ui.control.NumericEditField
        ContRadLabel                  matlab.ui.control.Label
        ContRadField                  matlab.ui.control.NumericEditField
        % Sample dims (subpanel keeps dims self-contained)
        SampDimHeaderLabel            matlab.ui.control.Label
        SampDimUnitDropDown           matlab.ui.control.DropDown
        SampDimSubPanel               matlab.ui.container.Panel
        SampDimSubGrid                matlab.ui.container.GridLayout
        SampLenLabel                  matlab.ui.control.Label
        SampLenField                  matlab.ui.control.NumericEditField
        SampWidLabel                  matlab.ui.control.Label
        SampWidField                  matlab.ui.control.NumericEditField
        SampRadLabel                  matlab.ui.control.Label
        SampRadField                  matlab.ui.control.NumericEditField
        % H, L, mu
        HLabel                        matlab.ui.control.Label
        HField                        matlab.ui.control.NumericEditField
        HUnitDropDown                 matlab.ui.control.DropDown
        LLabel                        matlab.ui.control.Label
        LField                        matlab.ui.control.NumericEditField
        LUnitDropDown                 matlab.ui.control.DropDown
        MuLabel                       matlab.ui.control.Label
        MuField                       matlab.ui.control.NumericEditField
        MuUnitDropDown                matlab.ui.control.DropDown
    end

    % ====================================================================
    % PRIVATE STATE
    % ====================================================================
    properties (Access = private)
        Arduino
        Timer
        IsRunning         = false
        StartTime
        ZeroMass          = 0
        CurrentData
        SidebarVisible    = false
        BestFitLine
        BlankTestData     = struct('time', [], 'mass', [], 'slope', 0, 'rsquared', 0)
        HasBlankTest      = false
        BlankSlope        = 0
        CalibrationFactor = 3090.5
    end

    % ====================================================================
    methods (Access = private)
    % ====================================================================

        % ----------------------------------------------------------------
        % STARTUP
        % ----------------------------------------------------------------
        function startupFcn(app)
            app.UIFigure.AutoResizeChildren = 'off';
            app.UIFigure.SizeChangedFcn = @(~,~) app.updateLayout();
            app.UIFigure.KeyPressFcn    = @(~, event) app.handleKeyPress(event);

            app.updateLayout();
            app.refreshPorts();

            grid(app.UIAxes, 'on');
            xlabel(app.UIAxes, 'Time (s)');
            ylabel(app.UIAxes, 'Mass (g)');
            title(app.UIAxes, 'Mass vs Time');
            hold(app.UIAxes, 'on');

            app.CurrentData = struct('time', [], 'mass', [], 'handle', [], ...
                'slope', [], 'rsquared', [], 'polyfit', [], 'permeability', []);

            % Button initial states (all off until connected)
            app.StopButton.Enable          = 'off';
            app.CalcPermButton.Enable      = 'off';
            app.StartButton.Enable         = 'off';
            app.ZeroButton.Enable          = 'off';
            app.RunBlankButton.Enable      = 'off';
            app.ClearBlankButton.Enable    = 'off';
            app.ViewBlankDetailsButton.Enable = 'off';
            app.CalibrateButton.Enable     = 'off';
            % app.GetRawButton.Enable        = 'off';

            uialert(app.UIFigure, ...
                'Please calibrate the scale before using the app.', ...
                'Calibration Required', 'Icon', 'warning');

            % Silently restore any previously saved bypass flow value
            try
                bypassFile = app.getBypassFilePath();
                if isfile(bypassFile)
                    S = load(bypassFile, 'savedSlope', 'savedHasTest', 'savedData', 'savedTime');
                    if S.savedHasTest
                        app.BlankSlope    = S.savedSlope;
                        app.HasBlankTest  = S.savedHasTest;
                        app.BlankTestData = S.savedData;
                        app.BypassStatusLabel.Text      = sprintf('Loaded  (saved %s)', ...
                            string(S.savedTime, 'MM dd'));
                        app.BypassStatusLabel.FontColor = [0 0.55 0];
                        app.BypassSlopeValue.Text       = sprintf('%.4f g/s', app.BlankSlope);
                        app.ClearBlankButton.Enable       = 'on';
                        app.ViewBlankDetailsButton.Enable = 'on';
                    end
                end
            catch
                % Non-critical — swallow silently
            end
        end

        % ----------------------------------------------------------------
        % LAYOUT
        % ----------------------------------------------------------------
        function updateLayout(app)
            figPos    = app.UIFigure.Position;
            figWidth  = figPos(3);
            figHeight = figPos(4);

            sidebarWidth    = 260;
            toggleWidth     = 30;
            rightPanelWidth = 215;

            if app.SidebarVisible
                app.ToggleSidebarButton.Position = ...
                    [figWidth - sidebarWidth - toggleWidth - 5, figHeight/2 - 25, toggleWidth, 50];
                app.SidebarPanel.Position = [figWidth - sidebarWidth, 1, sidebarWidth, figHeight];
                app.SidebarPanel.Visible  = 'on';
                availableWidth = figWidth - sidebarWidth - toggleWidth - 10;
            else
                app.ToggleSidebarButton.Position = ...
                    [figWidth - toggleWidth - 5, figHeight/2 - 25, toggleWidth, 50];
                app.SidebarPanel.Visible = 'off';
                availableWidth = figWidth - toggleWidth - 10;
            end

            leftPanelWidth = max(availableWidth - rightPanelWidth - 20, 300);
            app.LeftPanel.Position  = [10, 10, leftPanelWidth, figHeight - 20];
            app.RightPanel.Position = [leftPanelWidth + 20, 10, rightPanelWidth, figHeight - 20];

            controlHeight = 150;
            graphHeight   = max(figHeight - controlHeight - 50, 250);
            app.GraphPanel.Position   = [10, controlHeight + 20, leftPanelWidth - 20, graphHeight];
            app.ControlPanel.Position = [10, 10, leftPanelWidth - 20, controlHeight];

            axW = leftPanelWidth - 40;
            axH = graphHeight   - 40;
            if axW > 0 && axH > 0
                app.UIAxes.Position = [10, 10, axW, axH];
            end
        end

        % ----------------------------------------------------------------
        % PORTS
        % ----------------------------------------------------------------
        function refreshPorts(app)
            try
                ports = serialportlist("available");
                if isempty(ports)
                    app.PortDropDown.Items = {'No ports available'};
                else
                    app.PortDropDown.Items = ports;
                end
            catch
                app.PortDropDown.Items = {'Error reading ports'};
            end
        end

        % ----------------------------------------------------------------
        % UNIT CONVERSION
        % ----------------------------------------------------------------
        function siVal = convertToSI(~, value, unitStr)
            switch unitStr
                case 'kg/m³',  siVal = value;
                case 'g/cm³',  siVal = value * 1000;
                case 'g/mL',   siVal = value * 1000;
                case 'lb/ft³', siVal = value * 16.0185;
                case 'm/s²',   siVal = value;
                case 'ft/s²',  siVal = value * 0.3048;
                case 'm',      siVal = value;
                case 'cm',     siVal = value * 0.01;
                case 'mm',     siVal = value * 0.001;
                case 'in',     siVal = value * 0.0254;
                case 'ft',     siVal = value * 0.3048;
                case 'Pa·s',   siVal = value;
                case 'mPa·s',  siVal = value * 1e-3;
                case 'cP',     siVal = value * 1e-3;
                otherwise,     siVal = value;
            end
        end

        % ----------------------------------------------------------------
        % GET ALL CONSTANTS IN SI
        % ----------------------------------------------------------------
        function [rho, g, A, A_sample, H, L, mu] = getConstantsSI(app)
            rho = app.convertToSI(app.RhoField.Value, app.RhoUnitDropDown.Value);
            g   = app.convertToSI(app.GField.Value,   app.GUnitDropDown.Value);
            H   = app.convertToSI(app.HField.Value,   app.HUnitDropDown.Value);
            L   = app.convertToSI(app.LField.Value,   app.LUnitDropDown.Value);
            mu  = app.convertToSI(app.MuField.Value,  app.MuUnitDropDown.Value);

            if strcmp(app.ContShapeDropDown.Value, 'Rectangular')
                cL = app.convertToSI(app.ContLenField.Value, app.ContDimUnitDropDown.Value);
                cW = app.convertToSI(app.ContWidField.Value, app.ContDimUnitDropDown.Value);
                A  = cL * cW;

                sL       = app.convertToSI(app.SampLenField.Value, app.SampDimUnitDropDown.Value);
                sW       = app.convertToSI(app.SampWidField.Value, app.SampDimUnitDropDown.Value);
                A_sample = sL * sW;
            else
                cR = app.convertToSI(app.ContRadField.Value, app.ContDimUnitDropDown.Value);
                A  = pi * cR^2;

                sR       = app.convertToSI(app.SampRadField.Value, app.SampDimUnitDropDown.Value);
                A_sample = pi * sR^2;
            end
        end

        % ----------------------------------------------------------------
        % SHOW/HIDE DIM FIELDS BASED ON SHAPE
        % ----------------------------------------------------------------
        function updateDimFields(app)
            isRect = strcmp(app.ContShapeDropDown.Value, 'Rectangular');
            app.ContLenLabel.Visible = isRect;
            app.ContLenField.Visible = isRect;
            app.ContWidLabel.Visible = isRect;
            app.ContWidField.Visible = isRect;
            app.ContRadLabel.Visible = ~isRect;
            app.ContRadField.Visible = ~isRect;

            app.SampLenLabel.Visible = isRect;
            app.SampLenField.Visible = isRect;
            app.SampWidLabel.Visible = isRect;
            app.SampWidField.Visible = isRect;
            app.SampRadLabel.Visible = ~isRect;
            app.SampRadField.Visible = ~isRect;
        end

        % ----------------------------------------------------------------
        % CONNECTION
        % ----------------------------------------------------------------
        function connectArduino(app)
            try
                port     = app.PortDropDown.Value;
                baudRate = str2double(app.BaudRateDropDown.Value);
                if ~isempty(app.Arduino)
                    try delete(app.Arduino); catch; end
                end
                app.Arduino = serialport(port, baudRate);
                configureTerminator(app.Arduino, "LF");
                app.Arduino.Timeout = 10;
                pause(2);
                flush(app.Arduino);

                app.ConnectionStatus.Text      = 'Connected';
                app.ConnectionStatus.FontColor = [0 0.7 0];
                app.ConnectButton.Text         = 'Disconnect';
                app.StartButton.Enable         = 'on';
                app.ZeroButton.Enable          = 'on';
                app.RunBlankButton.Enable      = 'on';
                app.CalibrateButton.Enable     = 'on';
                % app.GetRawButton.Enable        = 'on';
            catch ME
                uialert(app.UIFigure, ...
                    sprintf('Connection failed:\n%s', getReport(ME,'basic','hyperlinks','off')), ...
                    'Connection Error');
                app.ConnectionStatus.Text      = 'Disconnected';
                app.ConnectionStatus.FontColor = [0.8 0 0];
            end
        end

        function disconnectArduino(app)
            try
                if ~isempty(app.Arduino); delete(app.Arduino); app.Arduino = []; end
                app.ConnectionStatus.Text      = 'Disconnected';
                app.ConnectionStatus.FontColor = [0.8 0 0];
                app.ConnectButton.Text         = 'Connect';
                app.StartButton.Enable         = 'off';
                app.ZeroButton.Enable          = 'off';
                app.RunBlankButton.Enable      = 'off';
                app.CalibrateButton.Enable     = 'off';
                % app.GetRawButton.Enable        = 'off';
            catch ME
                uialert(app.UIFigure, ...
                    sprintf('Disconnection error:\n%s', getReport(ME,'basic','hyperlinks','off')), 'Error');
            end
        end

        % ----------------------------------------------------------------
        % CALIBRATION
        % ----------------------------------------------------------------
        function rawValue = getRawReading(app)
            rawValue = 0;
            try
                flush(app.Arduino);
                writeline(app.Arduino, 'GET_RAW');
                startTime = tic;
                while toc(startTime) < 10
                    if app.Arduino.NumBytesAvailable > 0
                        response = strtrim(readline(app.Arduino));
                        if contains(response, 'RAW:')
                            val = str2double(extractAfter(response, 'RAW:'));
                            if ~isnan(val); rawValue = val; return; end
                        end
                    end
                    pause(0.1);
                end
            catch ME
                uialert(app.UIFigure, ...
                    sprintf('Reading failed:\n%s', getReport(ME,'basic','hyperlinks','off')), 'Error');
            end
        end

        % function testRawReading(app)
        %     try
        %         app.CalibrationStatus.Text      = 'Reading...';
        %         app.CalibrationStatus.FontColor = [0 0 0.8];
        %         drawnow;
        %         rawValue = getRawReading(app);
        %         if rawValue ~= 0
        %             app.CalibrationStatus.Text = sprintf('Raw: %d', rawValue);
        %             uialert(app.UIFigure, sprintf('Raw reading: %d', rawValue), 'Raw Value', 'Icon', 'info');
        %         else
        %             app.CalibrationStatus.Text      = 'No raw reading';
        %             app.CalibrationStatus.FontColor = [0.8 0 0];
        %             uialert(app.UIFigure, 'Failed to get raw reading.', 'Error');
        %         end
        %     catch ME
        %         uialert(app.UIFigure, ...
        %             sprintf('Test failed:\n%s', getReport(ME,'basic','hyperlinks','off')), 'Error');
        %     end
        % end

        function autoCalibrate(app)
            try
                knownMass = app.KnownMassField.Value;
                if knownMass <= 0
                    uialert(app.UIFigure, 'Please enter a valid known mass (> 0 g).', 'Invalid Input');
                    return;
                end

                % Step 1 — tare
                app.CalibrationStatus.Text      = 'Step 1: Taring...';
                app.CalibrationStatus.FontColor = [0 0 0.8]; drawnow;
                answer = uiconfirm(app.UIFigure, ...
                    'Step 1: Remove all weight from the scale, then click Continue.', ...
                    'Calibration - Step 1', 'Options', {'Continue','Cancel'}, ...
                    'DefaultOption', 1, 'Icon', 'info');
                if strcmp(answer, 'Cancel')
                    app.CalibrationStatus.Text      = 'Calibration cancelled';
                    app.CalibrationStatus.FontColor = [0.6 0.6 0.6]; return;
                end

                flush(app.Arduino);
                writeline(app.Arduino, 'TARE');
                pause(2);
                tared = false;
                for i = 1:10
                    if app.Arduino.NumBytesAvailable > 0
                        if contains(strtrim(readline(app.Arduino)), 'TARE_OK')
                            tared = true; break;
                        end
                    end
                    pause(0.1);
                end
                if ~tared
                    uialert(app.UIFigure, 'Failed to tare scale. Please try again.', 'Error');
                    app.CalibrationStatus.Text      = 'Tare failed';
                    app.CalibrationStatus.FontColor = [0.8 0 0]; return;
                end

                % Step 2 — place known weight
                app.CalibrationStatus.Text = 'Step 2: Reading...'; drawnow;
                answer = uiconfirm(app.UIFigure, ...
                    sprintf('Step 2: Place %.2f g weight on the scale, then click Continue.', knownMass), ...
                    'Calibration - Step 2', 'Options', {'Continue','Cancel'}, ...
                    'DefaultOption', 1, 'Icon', 'info');
                if strcmp(answer, 'Cancel')
                    app.CalibrationStatus.Text      = 'Calibration cancelled';
                    app.CalibrationStatus.FontColor = [0.6 0.6 0.6]; return;
                end
                pause(3);
                rawValue = getRawReading(app);
                if rawValue == 0 || isnan(rawValue)
                    uialert(app.UIFigure, 'Failed to get raw reading from scale.', 'Error');
                    app.CalibrationStatus.Text      = 'Read failed';
                    app.CalibrationStatus.FontColor = [0.8 0 0]; return;
                end

                % Step 3 — calculate
                app.CalibrationStatus.Text = 'Step 3: Calculating...'; drawnow;
                newCalFactor = rawValue / knownMass;
                if newCalFactor <= 0 || isinf(newCalFactor) || isnan(newCalFactor)
                    uialert(app.UIFigure, 'Calculated calibration factor is invalid.', 'Error');
                    app.CalibrationStatus.Text      = 'Calculation failed';
                    app.CalibrationStatus.FontColor = [0.8 0 0]; return;
                end

                % Step 4 — send to Arduino
                app.CalibrationStatus.Text = 'Step 4: Sending to Arduino...'; drawnow;
                flush(app.Arduino);
                writeline(app.Arduino, sprintf('SET_CAL:%.2f', newCalFactor));
                confirmed = false;
                startTime = tic;
                while toc(startTime) < 5
                    if app.Arduino.NumBytesAvailable > 0
                        if contains(strtrim(readline(app.Arduino)), 'CAL_OK:')
                            confirmed = true; break;
                        end
                    end
                    pause(0.1);
                end

                if confirmed
                    app.CalibrationFactor    = newCalFactor;
                    app.CalFactorField.Value = newCalFactor;
                    app.CalibrationStatus.Text      = 'Calibrated!';
                    app.CalibrationStatus.FontColor = [0 0.6 0];
                    uialert(app.UIFigure, ...
                        sprintf('Calibration successful!\n\nRaw reading: %d\nKnown mass: %.2f g\nNew cal factor: %.2f', ...
                                rawValue, knownMass, newCalFactor), ...
                        'Calibration Complete', 'Icon', 'success');
                else
                    uialert(app.UIFigure, ...
                        'Factor sent but Arduino did not confirm. It may still have been set.', 'Warning');
                    app.CalibrationStatus.Text      = 'Sent (unconfirmed)';
                    app.CalibrationStatus.FontColor = [0.8 0.5 0];
                end
            catch ME
                uialert(app.UIFigure, ...
                    sprintf('Calibration failed:\n%s', getReport(ME,'basic','hyperlinks','off')), 'Error');
                app.CalibrationStatus.Text      = 'Failed';
                app.CalibrationStatus.FontColor = [0.8 0 0];
            end
        end

        % ----------------------------------------------------------------
        % ZEROING
        % ----------------------------------------------------------------
        function zeroScale(app)
            try
                flush(app.Arduino);
                pause(6);
                mass = NaN; attempts = 0;
                while isnan(mass) && attempts < 3
                    if app.Arduino.NumBytesAvailable > 0
                        data = readline(app.Arduino);
                        if contains(data, 'average')
                            parts = strsplit(char(data), '\t');
                            if length(parts) >= 2
                                mass = str2double(parts{end});
                            end
                        end
                    end
                    attempts = attempts + 1; pause(1);
                end
                if ~isnan(mass)
                    app.ZeroMass = mass;
                    uialert(app.UIFigure, sprintf('Scale zeroed at %.5f g', mass), 'Zero Set', 'Icon', 'success');
                else
                    uialert(app.UIFigure, 'Could not get valid reading. Try again.', 'Zero Error');
                end
            catch ME
                uialert(app.UIFigure, ...
                    sprintf('Zeroing failed:\n%s', getReport(ME,'basic','hyperlinks','off')), 'Error');
            end
        end

        % ----------------------------------------------------------------
        % DATA ACQUISITION
        % ----------------------------------------------------------------
        function startAcquisition(app)
            if isempty(app.Arduino)
                uialert(app.UIFigure, 'Please connect to Arduino before starting.', 'Not Connected');
                return;
            end
            app.IsRunning = true;
            app.StartTime = datetime('now');

            app.CurrentData.time        = [];
            app.CurrentData.mass        = [];
            app.CurrentData.slope       = [];
            app.CurrentData.rsquared    = [];
            app.CurrentData.polyfit     = [];
            app.CurrentData.permeability = [];

            if ~isempty(app.CurrentData.handle) && isvalid(app.CurrentData.handle)
                delete(app.CurrentData.handle);
            end
            if ~isempty(app.BestFitLine) && isvalid(app.BestFitLine)
                delete(app.BestFitLine);
            end
            cla(app.UIAxes);

            app.SlopeValue.Text = '---';
            app.R2Value.Text    = '---';
            app.kValue.Text     = '---';

            app.StartButton.Enable    = 'off';
            app.StopButton.Enable     = 'on';
            app.ZeroButton.Enable     = 'off';
            app.CalcPermButton.Enable = 'off';
            app.disableConstants();
            flush(app.Arduino);

            app.Timer = timer('ExecutionMode', 'fixedRate', 'Period', 1.0, ...
                              'TimerFcn', @(~,~) app.acquireData());
            start(app.Timer);
        end

        function acquireData(app)
            try
                if app.Arduino.NumBytesAvailable > 0
                    data = readline(app.Arduino);
                    if contains(data, 'average')
                        parts = strsplit(char(data), '\t');
                        if length(parts) >= 2
                            mass = str2double(parts{end}) - app.ZeroMass;
                        else; return; 
                        end
                    else; return; 
                    end
                    if isnan(mass); return; end

                    elapsed = seconds(datetime('now') - app.StartTime);
                    app.CurrentData.time(end+1) = elapsed;
                    app.CurrentData.mass(end+1) = mass;
                    app.CurrentMassValue.Text   = sprintf('%.2f g', mass);
                    app.ElapsedValue.Text       = sprintf('%.1f s', elapsed);

                    if isempty(app.CurrentData.handle) || ~isvalid(app.CurrentData.handle)
                        app.CurrentData.handle = plot(app.UIAxes, ...
                            app.CurrentData.time, app.CurrentData.mass, ...
                            'b-o', 'LineWidth', 1.5, 'MarkerSize', 6);
                    else
                        app.CurrentData.handle.XData = app.CurrentData.time;
                        app.CurrentData.handle.YData = app.CurrentData.mass;
                    end
                    if elapsed >= app.RuntimeField.Value
                        app.stopAcquisition();
                    end
                end
            catch ME
                safeMsg = strrep(getReport(ME,'basic','hyperlinks','off'), '%', '%%');
                warning('ModifiedPermApp:DataAcquisition', ['Data acquisition error: ' safeMsg]);
            end
        end

        function stopAcquisition(app)
            if ~isempty(app.Timer) && isvalid(app.Timer)
                stop(app.Timer); delete(app.Timer);
            end
            app.IsRunning             = false;
            app.StartButton.Enable    = 'on';
            app.StopButton.Enable     = 'off';
            app.ZeroButton.Enable     = 'on';
            app.CalcPermButton.Enable = 'on';
            app.enableConstants();
        end

        function disableConstants(app)
            fields = {app.RhoField, app.GField, ...
                      app.ContLenField, app.ContWidField, app.ContRadField, ...
                      app.SampLenField, app.SampWidField, app.SampRadField, ...
                      app.HField, app.LField, app.MuField};
            dropdowns = {app.RhoUnitDropDown, app.GUnitDropDown, ...
                         app.ContShapeDropDown, app.ContDimUnitDropDown, ...
                         app.SampDimUnitDropDown, ...
                         app.HUnitDropDown, app.LUnitDropDown, app.MuUnitDropDown};
            for i = 1:length(fields);    fields{i}.Enable    = 'off'; end
            for i = 1:length(dropdowns); dropdowns{i}.Enable = 'off'; end
        end

        function enableConstants(app)
            fields = {app.RhoField, app.GField, ...
                      app.ContLenField, app.ContWidField, app.ContRadField, ...
                      app.SampLenField, app.SampWidField, app.SampRadField, ...
                      app.HField, app.LField, app.MuField};
            dropdowns = {app.RhoUnitDropDown, app.GUnitDropDown, ...
                         app.ContShapeDropDown, app.ContDimUnitDropDown, ...
                         app.SampDimUnitDropDown, ...
                         app.HUnitDropDown, app.LUnitDropDown, app.MuUnitDropDown};
            for i = 1:length(fields);    fields{i}.Enable    = 'on'; end
            for i = 1:length(dropdowns); dropdowns{i}.Enable = 'on'; end
        end

        % ----------------------------------------------------------------
        % PERMEABILITY CALCULATION
        % ----------------------------------------------------------------
        function calculatePermeability(app)
            if length(app.CurrentData.time) < 2
                uialert(app.UIFigure, 'Insufficient data. Please collect data first.', 'No Data');
                return;
            end
            time = app.CurrentData.handle.XData(:);
            mass = app.CurrentData.handle.YData(:);

            p     = polyfit(time, mass, 1);
            slope = p(1);

            slope_corrected    = slope;
            correction_applied = false;

            if app.HasBlankTest
                [~, ~, A_cont, A_samp, ~, ~, ~] = app.getConstantsSI();
                if A_cont > 0
                    gap_fraction = max((A_cont - A_samp) / A_cont, 0);
                else
                    gap_fraction = 1;
                end
                scaled_bypass      = app.BlankSlope * gap_fraction;
                slope_corrected    = slope - scaled_bypass;
                correction_applied = true;
                if slope_corrected <= 0
                    uialert(app.UIFigure, ...
                        sprintf(['Warning: Corrected slope is negative!\n\n' ...
                                 'Measured flow:       %.4f g/s\n' ...
                                 'Raw bypass flow:     %.4f g/s\n' ...
                                 'Gap fraction:        %.2f\n' ...
                                 'Scaled bypass flow:  %.4f g/s\n' ...
                                 'Corrected flow:      %.4f g/s\n\n' ...
                                 'The scaled bypass is still higher than total flow.\n' ...
                                 'Check that the sample and container areas are correct.'], ...
                                 slope, app.BlankSlope, gap_fraction, scaled_bypass, slope_corrected), ...
                        'Invalid Correction', 'Icon', 'warning');
                    return;
                end
                if slope_corrected < 0.1 * slope
                    uialert(app.UIFigure, ...
                        sprintf(['Warning: Bypass correction is very large!\n\n' ...
                                 'Measured flow:       %.4f g/s\n' ...
                                 'Raw bypass flow:     %.4f g/s\n' ...
                                 'Gap fraction:        %.2f\n' ...
                                 'Scaled bypass flow:  %.4f g/s (%.0f%% of measured)\n' ...
                                 'Sample flow:         %.4f g/s\n\n' ...
                                 'Most flow is bypassing the sample.\n' ...
                                 'Results may have high uncertainty.'], ...
                                 slope, app.BlankSlope, gap_fraction, scaled_bypass, ...
                                 (scaled_bypass/slope)*100, slope_corrected), ...
                        'High Bypass Flow', 'Icon', 'warning');
                end
            end

            slope_for_calc = slope_corrected;
            yfit    = polyval(p, time);
            SSresid = sum((mass - yfit).^2);
            SStotal = sum((mass - mean(mass)).^2);
            rsq     = 1 - SSresid/SStotal;

            app.CurrentData.slope       = slope_for_calc;
            app.CurrentData.rsquared    = rsq;
            app.CurrentData.polyfit     = p;

            [rho, g, ~, A_sample, H, L, mu] = app.getConstantsSI();
            slope_SI = slope_for_calc / 1000;
            k = (slope_SI * mu * L) / (rho^2 * g * A_sample * H);
            app.CurrentData.permeability = k;

            if correction_applied
                app.SlopeValue.Text = sprintf('%.4e g/s (corr.)', slope_corrected);
            else
                app.SlopeValue.Text = sprintf('%.4e g/s', slope_for_calc);
            end
            app.R2Value.Text = sprintf('%.4f', rsq);
            app.kValue.Text  = sprintf('%.4e m²', k);
        end

        function drawBestFit(app)
            if ~isempty(app.BestFitLine) && isvalid(app.BestFitLine)
                delete(app.BestFitLine);
            end
            if isempty(app.CurrentData.polyfit) || length(app.CurrentData.time) < 2
                return;
            end
            time = app.CurrentData.handle.XData;
            tfit = linspace(min(time), max(time), 100);
            mfit = polyval(app.CurrentData.polyfit, tfit);
            app.BestFitLine = plot(app.UIAxes, tfit, mfit, 'r--', 'LineWidth', 2);
            legend(app.UIAxes, 'Measured Data', 'Best Fit Line');
        end

        function calculateAndFit(app)
            app.calculatePermeability();
            app.drawBestFit();
        end

        % ----------------------------------------------------------------
        % BYPASS FLOW PERSISTENCE
        % ----------------------------------------------------------------
        function bypassFile = getBypassFilePath(~)
            % prefdir is a fixed user-specific folder that MATLAB always
            % resolves to the same location regardless of the current
            % working directory or how the app was launched
            bypassFile = fullfile(prefdir, 'BypassFlowData.mat');
        end

        function saveBypassData(app)
            % Called automatically after a successful blank test
            try
                bypassFile   = app.getBypassFilePath();
                savedSlope   = app.BlankSlope;
                savedHasTest = app.HasBlankTest;     
                savedData    = app.BlankTestData;    
                savedTime    = datetime('now');      
                save(bypassFile, 'savedSlope', 'savedHasTest', 'savedData', 'savedTime');
            catch ME
                warning('ModifiedPermApp:SaveBypass', ...
                    'Could not save bypass data: %s', ME.message);
            end
        end

        function setManualBypass(app)
            val = app.ManualBypassField.Value;
            if val <= 0
                uialert(app.UIFigure, 'Please enter a bypass flow value greater than 0.', 'Invalid Input');
                return;
            end
            app.BlankSlope   = val;
            app.HasBlankTest = true;
            app.BlankTestData.slope = val;
            app.BypassStatusLabel.Text      = sprintf('Manual (%.4f g/s)', val);
            app.BypassStatusLabel.FontColor = [0 0.55 0];
            app.BypassSlopeValue.Text       = sprintf('%.4f g/s', val);
            app.ClearBlankButton.Enable       = 'on';
            app.ViewBlankDetailsButton.Enable = 'on';
            app.saveBypassData();
        end

        % ----------------------------------------------------------------
        % BYPASS FLOW (blank test)
        % ----------------------------------------------------------------
        function runBlankTest(app)
            try
                answer = uiconfirm(app.UIFigure, ...
                    sprintf('Remove the sample from the container completely.\n\nThe container should be EMPTY.\n\nThis measures how much water flows through gaps/bypasses.'), ...
                    'Blank Test - Remove Sample', ...
                    'Options', {'Ready - Start Test','Cancel'}, ...
                    'DefaultOption', 1, 'Icon', 'warning');
                if strcmp(answer, 'Cancel'); return; end

                app.BypassStatusLabel.Text      = 'Running blank test...';
                app.BypassStatusLabel.FontColor = [0 0 0.8];
                app.RunBlankButton.Enable       = 'off';
                app.StartButton.Enable          = 'off';
                drawnow;

                app.BlankTestData.time = [];
                app.BlankTestData.mass = [];
                app.IsRunning  = true;
                app.StartTime  = datetime('now');
                flush(app.Arduino);

                app.Timer = timer('ExecutionMode', 'fixedRate', 'Period', 1.0, ...
                                  'TimerFcn', @(~,~) app.acquireBlankData());
                start(app.Timer);
            catch ME
                app.IsRunning = false;
                if ~isempty(app.Timer) && isvalid(app.Timer)
                    stop(app.Timer); delete(app.Timer);
                end
                app.RunBlankButton.Enable = 'on';
                app.StartButton.Enable    = 'on';
                uialert(app.UIFigure, ...
                    sprintf('Blank test failed:\n%s', getReport(ME,'basic','hyperlinks','off')), 'Error');
            end
        end

        function acquireBlankData(app)
            try
                if app.Arduino.NumBytesAvailable > 0
                    data = readline(app.Arduino);
                    if contains(data, 'average')
                        parts = strsplit(char(data), '\t');
                        if length(parts) >= 2
                            mass = str2double(parts{end});
                        else; return; 
                        end
                    else; return; 
                    end
                    if isnan(mass); return; 
                    end

                    elapsed = seconds(datetime('now') - app.StartTime);
                    app.BlankTestData.time(end+1) = elapsed;
                    app.BlankTestData.mass(end+1) = mass;
                    app.BypassStatusLabel.Text = sprintf('Testing... %.0f s', elapsed);

                    if elapsed >= 30
                        if ~isempty(app.Timer) && isvalid(app.Timer)
                            stop(app.Timer); delete(app.Timer);
                        end
                        app.IsRunning = false;
                        app.finishBlankTest();
                    end
                end
            catch ME
                safeMsg = strrep(getReport(ME,'basic','hyperlinks','off'), '%', '%%');
                warning('ModifiedPermApp:BlankAcquisition', ['Blank data error: ' safeMsg]);
            end
        end

        function finishBlankTest(app)
            try
                if length(app.BlankTestData.time) >= 3
                    time = app.BlankTestData.time(:);
                    mass = app.BlankTestData.mass(:);
                    p    = polyfit(time, mass, 1);
                    app.BlankTestData.slope = p(1);
                    yfit    = polyval(p, time);
                    SSresid = sum((mass - yfit).^2);
                    SStotal = sum((mass - mean(mass)).^2);
                    app.BlankTestData.rsquared = 1 - SSresid/SStotal;

                    app.BlankSlope   = app.BlankTestData.slope;
                    app.HasBlankTest = true;

                    app.BypassStatusLabel.Text      = 'Bypass test complete';
                    app.BypassStatusLabel.FontColor = [0 0.6 0];
                    app.BypassSlopeValue.Text       = sprintf('%.4f g/s', app.BlankSlope);
                    app.ClearBlankButton.Enable       = 'on';
                    app.ViewBlankDetailsButton.Enable = 'on';

                    % Persist so it reloads next session automatically
                    app.saveBypassData();

                    uialert(app.UIFigure, ...
                        sprintf('Blank test complete!\n\nBypass flow rate: %.4f g/s\nR-squared: %.4f\n\nThis will be automatically subtracted from future measurements.', ...
                                app.BlankSlope, app.BlankTestData.rsquared), ...
                        'Blank Test Complete', 'Icon', 'success');
                else
                    uialert(app.UIFigure, 'Insufficient data collected. Please try again.', 'Blank Test Failed');
                    app.BypassStatusLabel.Text      = 'Test failed — retry';
                    app.BypassStatusLabel.FontColor = [0.8 0 0];
                end
            catch ME
                uialert(app.UIFigure, ...
                    sprintf('Error finishing blank test:\n%s', getReport(ME,'basic','hyperlinks','off')), 'Error');
            end
            app.RunBlankButton.Enable = 'on';
            app.StartButton.Enable    = 'on';
        end

        function clearBlankTest(app)
            answer = uiconfirm(app.UIFigure, ...
                'Clear the bypass flow correction? You will need to run a new blank test.', ...
                'Clear Bypass', 'Options', {'Clear','Cancel'}, 'DefaultOption', 2);
            if strcmp(answer, 'Clear')
                app.BlankTestData = struct('time', [], 'mass', [], 'slope', 0, 'rsquared', 0);
                app.HasBlankTest  = false;
                app.BlankSlope    = 0;
                app.BypassStatusLabel.Text      = 'No bypass test run';
                app.BypassStatusLabel.FontColor = [0.6 0.6 0.6];
                app.BypassSlopeValue.Text       = '--- g/s';
                app.ClearBlankButton.Enable       = 'off';
                app.ViewBlankDetailsButton.Enable = 'off';
                % Remove the saved file so it does not reload on next launch
                try
                    f = app.getBypassFilePath();
                    if isfile(f); delete(f); end
                catch
                end
            end
        end

        function viewBlankDetails(app)
            if app.HasBlankTest && ~isempty(app.BlankTestData.time)
                uialert(app.UIFigure, ...
                    sprintf(['Bypass Flow Test Details\n' ...
                             '================================\n\n' ...
                             'Bypass Flow Rate: %.4f g/s\n' ...
                             'R-squared: %.4f\n' ...
                             'Data Points: %d\n' ...
                             'Test Duration: %.1f seconds\n\n' ...
                             'This flow rate is automatically subtracted\n' ...
                             'from all sample measurements to correct for\n' ...
                             'water bypassing the sample.\n\n' ...
                             'Re-run if container setup changes.'], ...
                            app.BlankSlope, app.BlankTestData.rsquared, ...
                            length(app.BlankTestData.time), max(app.BlankTestData.time)), ...
                    'Bypass Flow Details', 'Icon', 'info');
            end
        end

        % ----------------------------------------------------------------
        % EXPORT
        % ----------------------------------------------------------------
        function exportData(app, format)
            if isempty(app.CurrentData.time)
                uialert(app.UIFigure, 'No data to export. Please collect data first.', 'No Data');
                return;
            end
            switch format
                case 'csv',  [file, path] = uiputfile('*.csv',  'Save Data');
                case 'mat',  [file, path] = uiputfile('*.mat',  'Save Data');
                case 'xlsx', [file, path] = uiputfile('*.xlsx', 'Save Data');
            end
            if isequal(file, 0); return; end

            % uiputfile can return a string type on newer MATLAB — force char
            % so fullfile, fopen, and save all behave consistently
            fullpath = char(fullfile(char(path), char(file)));

            try
                switch format
                    case 'csv',  app.exportCSV(fullpath);
                    case 'mat',  app.exportMAT(fullpath);
                    case 'xlsx', app.exportExcel(fullpath);
                end

                % Confirm the file actually exists and has content
                info = dir(fullpath);
                if ~isempty(info) && info.bytes > 0
                    uialert(app.UIFigure, ...
                        sprintf('Exported successfully!\n\nFile: %s\nSize: %.1f KB', ...
                                fullpath, info.bytes / 1024), ...
                        'Export Complete', 'Icon', 'success');
                else
                    uialert(app.UIFigure, ...
                        sprintf('File was created but appears empty.\n\nPath: %s\n\nCheck that the folder exists and you have write permission.', fullpath), ...
                        'Export Warning', 'Icon', 'warning');
                end
            catch ME
                uialert(app.UIFigure, ...
                    sprintf('Export failed:\n%s', getReport(ME,'basic','hyperlinks','off')), 'Export Error');
            end
        end

        function [contStr, sampStr] = getDimStrings(app)
            cUnit = app.ContDimUnitDropDown.Value;
            sUnit = app.SampDimUnitDropDown.Value;
            if strcmp(app.ContShapeDropDown.Value, 'Rectangular')
                contStr = sprintf('%.4f x %.4f %s', ...
                    app.ContLenField.Value, app.ContWidField.Value, cUnit);

                sampStr = sprintf('%.4f x %.4f %s', ...
                    app.SampLenField.Value, app.SampWidField.Value, sUnit);
            else
                contStr = sprintf('r=%.4f %s', app.ContRadField.Value, cUnit);

                sampStr = sprintf('r=%.4f %s', app.SampRadField.Value, sUnit);
            end
        end

        function exportCSV(app, filepath)
            % Guarantee the .csv extension is present
            if ~endsWith(filepath, '.csv')
                filepath = [filepath '.csv'];
            end

            [rho_si, g_si, A_si, A_sample_si, H_si, L_si, mu_si] = app.getConstantsSI();
            [contStr, sampStr] = app.getDimStrings();

            fid = fopen(filepath, 'w');
            if fid == -1
                error('Cannot open file for writing: %s\nCheck the path exists and you have write permission.', filepath);
            end

            try
                fprintf(fid, 'Constants (entered values)\n');
                fprintf(fid, 'Density,%f,%s\n',                   app.RhoField.Value, app.RhoUnitDropDown.Value);
                fprintf(fid, 'Gravity,%f,%s\n',                   app.GField.Value,   app.GUnitDropDown.Value);
                fprintf(fid, 'Container Shape/Dims,%s\n',         contStr);
                fprintf(fid, 'Container Area,%e,m2\n',            A_si);
                fprintf(fid, 'Sample Shape/Dims,%s\n',            sampStr);
                fprintf(fid, 'Sample Area,%e,m2\n',               A_sample_si);
                fprintf(fid, 'Height,%f,%s\n',                    app.HField.Value,  app.HUnitDropDown.Value);
                fprintf(fid, 'Length,%f,%s\n',                    app.LField.Value,  app.LUnitDropDown.Value);
                fprintf(fid, 'Viscosity,%f,%s\n',                 app.MuField.Value, app.MuUnitDropDown.Value);
                fprintf(fid, '\nConstants (SI)\n');
                fprintf(fid, 'Density (kg/m3),%f\n',     rho_si);
                fprintf(fid, 'Gravity (m/s2),%f\n',      g_si);
                fprintf(fid, 'Container Area (m2),%e\n', A_si);
                fprintf(fid, 'Sample Area (m2),%e\n',    A_sample_si);
                fprintf(fid, 'Height (m),%f\n',          H_si);
                fprintf(fid, 'Length (m),%f\n',          L_si);
                fprintf(fid, 'Viscosity (Pa*s),%f\n',    mu_si);
                fprintf(fid, '\nBypass Flow\n');
                if app.HasBlankTest
                    fprintf(fid, 'Bypass Flow (g/s),%f\nCorrection Applied,Yes\n', app.BlankSlope);
                else
                    fprintf(fid, 'Bypass Flow (g/s),N/A\nCorrection Applied,No\n');
                end
                fprintf(fid, '\nMeasurement Data\nTime (s),Mass (g)\n');
                t = app.CurrentData.time(:);
                m = app.CurrentData.mass(:);
                for j = 1:length(t)
                    fprintf(fid, '%.6f,%.6f\n', t(j), m(j));
                end
                if ~isempty(app.CurrentData.permeability)
                    fprintf(fid, '\nAnalysis Results\n');
                    fprintf(fid, 'Slope (g/s),%e\n',       app.CurrentData.slope);
                    fprintf(fid, 'R-squared,%f\n',         app.CurrentData.rsquared);
                    fprintf(fid, 'Permeability (m2),%e\n', app.CurrentData.permeability);
                end
            catch ME
                fclose(fid);
                rethrow(ME);   % propagates to exportData's catch block
            end
            fclose(fid);
        end

        function exportMAT(app, filepath)
            % save() is unreliable if the extension is missing — ensure it
            if ~endsWith(filepath, '.mat')
                filepath = [filepath '.mat'];
            end

            [rho_si, g_si, A_si, A_sample_si, H_si, L_si, mu_si] = app.getConstantsSI();
            [contStr, sampStr] = app.getDimStrings();

            data = app.CurrentData;
            constants = struct( ...
                'rho',    app.RhoField.Value, 'rho_unit', app.RhoUnitDropDown.Value, 'rho_SI', rho_si, ...
                'g',      app.GField.Value,   'g_unit',   app.GUnitDropDown.Value,   'g_SI',   g_si, ...
                'container_shape_dims', contStr,  'A_container_SI', A_si, ...
                'sample_shape_dims',    sampStr,  'A_sample_SI',    A_sample_si, ...
                'H',      app.HField.Value,  'H_unit',  app.HUnitDropDown.Value,  'H_SI',  H_si, ...
                'L',      app.LField.Value,  'L_unit',  app.LUnitDropDown.Value,  'L_SI',  L_si, ...
                'mu',     app.MuField.Value, 'mu_unit', app.MuUnitDropDown.Value, 'mu_SI', mu_si, ...
                'blank_slope', app.BlankSlope, 'blank_corrected', app.HasBlankTest);
            save(filepath, 'data', 'constants');
        end

        function exportExcel(app, filepath)
            [rho_si, g_si, A_si, A_sample_si, H_si, L_si, mu_si] = app.getConstantsSI();
            [contStr, sampStr] = app.getDimStrings();
            T = table(app.CurrentData.time(:), app.CurrentData.mass(:), ...
                'VariableNames', {'Time_s', 'Mass_g'});
            writetable(T, filepath, 'Sheet', 'Data');
            constants = {'Constant',         'Entered Value / Description',                      'SI Value',   'SI Unit';
                         'Density',           sprintf('%g %s', app.RhoField.Value, app.RhoUnitDropDown.Value), rho_si,      'kg/m3';
                         'Gravity',           sprintf('%g %s', app.GField.Value,   app.GUnitDropDown.Value),   g_si,        'm/s2';
                         'Container Dims',    contStr,                                             A_si,        'm2 (area)';
                         'Sample Dims',       sampStr,                                             A_sample_si, 'm2 (area)';
                         'Height',            sprintf('%g %s', app.HField.Value,   app.HUnitDropDown.Value),   H_si,        'm';
                         'Length',            sprintf('%g %s', app.LField.Value,   app.LUnitDropDown.Value),   L_si,        'm';
                         'Viscosity',         sprintf('%g %s', app.MuField.Value,  app.MuUnitDropDown.Value),  mu_si,       'Pa*s';
                         'Bypass Flow (g/s)', app.BlankSlope,                                     '',          ''};
            writecell(constants, filepath, 'Sheet', 'Constants');
            if ~isempty(app.CurrentData.permeability)
                results = {'Parameter','Value','Units';
                           'Slope',        app.CurrentData.slope,        'g/s';
                           'R-squared',    app.CurrentData.rsquared,     '';
                           'Permeability', app.CurrentData.permeability, 'm2'};
                writecell(results, filepath, 'Sheet', 'Analysis');
            end
        end

        % ----------------------------------------------------------------
        % SPACEBAR TOGGLE
        % ----------------------------------------------------------------
        function handleKeyPress(app, event)
            if strcmp(event.Key, 'space')
                if app.IsRunning && strcmp(app.StopButton.Enable, 'on')
                    app.stopAcquisition();
                elseif ~app.IsRunning && strcmp(app.StartButton.Enable, 'on')
                    app.startAcquisition();
                end
            end
        end

        function toggleSidebar(app)
            app.SidebarVisible = ~app.SidebarVisible;
            if app.SidebarVisible
                app.ToggleSidebarButton.Text = '>';
            else
                app.ToggleSidebarButton.Text = '<';
            end
            app.updateLayout();
        end

    end

    % ====================================================================
    % COMPONENT INITIALIZATION
    % ====================================================================
    methods (Access = private)

        function createComponents(app)
            % ---- Figure ----
            app.UIFigure          = uifigure('Visible', 'off');
            app.UIFigure.Position = [100 100 1200 700];
            app.UIFigure.Name     = 'Permeability Testing System';
            app.UIFigure.Resize   = 'on';

            % ============================================================
            % LEFT PANEL
            % ============================================================
            app.LeftPanel             = uipanel(app.UIFigure, 'Title', '', 'BorderType', 'none');

            app.GraphPanel            = uipanel(app.LeftPanel, 'Title', 'Mass vs Time', ...
                                          'FontWeight', 'bold', 'BorderType', 'line');
            app.UIAxes                = uiaxes(app.GraphPanel);
            app.UIAxes.Position       = [10 10 900 450];
            xlabel(app.UIAxes, 'Time (s)');
            ylabel(app.UIAxes, 'Mass (g)');
            grid(app.UIAxes, 'on');
            hold(app.UIAxes, 'on');

            app.ControlPanel          = uipanel(app.LeftPanel, 'Title', 'Measurement Controls', 'FontWeight', 'bold');
            app.ControlGrid           = uigridlayout(app.ControlPanel);
            app.ControlGrid.ColumnWidth = {'fit','1x','fit','fit'};
            app.ControlGrid.RowHeight   = {25, 25, 25, 30};
            app.ControlGrid.RowSpacing  = 8;
            app.ControlGrid.Padding     = [5 5 5 2];

            app.CurrentMassLabel      = uilabel(app.ControlGrid, 'Text', 'Current Mass:');
            app.CurrentMassLabel.Layout.Row = 1; app.CurrentMassLabel.Layout.Column = 1;
            app.CurrentMassValue      = uilabel(app.ControlGrid, 'Text', '0.00 g', 'FontWeight', 'bold');
            app.CurrentMassValue.Layout.Row = 1; app.CurrentMassValue.Layout.Column = 2;

            app.ElapsedLabel          = uilabel(app.ControlGrid, 'Text', 'Elapsed:');
            app.ElapsedLabel.Layout.Row = 2; app.ElapsedLabel.Layout.Column = 1;
            app.ElapsedValue          = uilabel(app.ControlGrid, 'Text', '0.0 s', 'FontWeight', 'bold');
            app.ElapsedValue.Layout.Row = 2; app.ElapsedValue.Layout.Column = 2;

            app.RuntimeLabel          = uilabel(app.ControlGrid, 'Text', 'Runtime:');
            app.RuntimeLabel.Layout.Row = 3; app.RuntimeLabel.Layout.Column = 1;
            app.RuntimeField          = uieditfield(app.ControlGrid, 'numeric', 'Value', 60);
            app.RuntimeField.Layout.Row = 3; app.RuntimeField.Layout.Column = 2;
            app.RuntimeUnits          = uilabel(app.ControlGrid, 'Text', 'seconds');
            app.RuntimeUnits.Layout.Row = 3; app.RuntimeUnits.Layout.Column = 3;

            app.ZeroButton = uibutton(app.ControlGrid, 'push', 'Text', 'Zero', ...
                'Enable', 'off', 'ButtonPushedFcn', @(~,~) app.zeroScale());
            app.ZeroButton.Layout.Row = 1; app.ZeroButton.Layout.Column = 4;

            app.StartButton = uibutton(app.ControlGrid, 'push', 'Text', 'Start', ...
                'BackgroundColor', [0.2 0.8 0.2], 'Enable', 'off', ...
                'ButtonPushedFcn', @(~,~) app.startAcquisition());
            app.StartButton.Layout.Row = 2; app.StartButton.Layout.Column = 4;

            app.StopButton = uibutton(app.ControlGrid, 'push', 'Text', 'Stop', ...
                'BackgroundColor', [0.9 0.2 0.2], ...
                'ButtonPushedFcn', @(~,~) app.stopAcquisition());
            app.StopButton.Layout.Row = 3; app.StopButton.Layout.Column = 4;

            app.ExportCSVButton = uibutton(app.ControlGrid, 'push', 'Text', 'Export CSV', ...
                'ButtonPushedFcn', @(~,~) app.exportData('csv'));
            app.ExportCSVButton.Layout.Row = 4; app.ExportCSVButton.Layout.Column = 1;
            app.ExportMATButton = uibutton(app.ControlGrid, 'push', 'Text', 'Export MAT', ...
                'ButtonPushedFcn', @(~,~) app.exportData('mat'));
            app.ExportMATButton.Layout.Row = 4; app.ExportMATButton.Layout.Column = 2;
            app.ExportExcelButton = uibutton(app.ControlGrid, 'push', 'Text', 'Export Excel', ...
                'ButtonPushedFcn', @(~,~) app.exportData('xlsx'));
            app.ExportExcelButton.Layout.Row = 4; app.ExportExcelButton.Layout.Column = 3;

            % ============================================================
            % RIGHT PANEL  — Analysis Results + Bypass Flow
            % ============================================================
            app.RightPanel      = uipanel(app.UIFigure, 'BorderType', 'none');
            app.RightGrid       = uigridlayout(app.RightPanel);
            app.RightGrid.ColumnWidth = {'1x'};
            app.RightGrid.RowHeight   = {'fit', 'fit'};
            app.RightGrid.Padding     = [5 5 5 5];
            app.RightGrid.RowSpacing  = 10;

            % --- Analysis Results ---
            app.AnalysisPanel = uipanel(app.RightGrid, 'Title', 'Analysis Results', ...
                'FontWeight', 'bold', 'BorderType', 'line');
            app.AnalysisPanel.Layout.Row = 1; app.AnalysisPanel.Layout.Column = 1;

            app.AnalysisGrid = uigridlayout(app.AnalysisPanel);
            app.AnalysisGrid.ColumnWidth = {'fit','1x'};
            app.AnalysisGrid.RowHeight   = {22, 22, 22, 30, 30};
            app.AnalysisGrid.Padding     = [10 10 10 10];
            app.AnalysisGrid.RowSpacing  = 8;

            app.SlopeLabel = uilabel(app.AnalysisGrid, 'Text', 'Slope:');
            app.SlopeLabel.Layout.Row = 1; app.SlopeLabel.Layout.Column = 1;
            app.SlopeValue = uilabel(app.AnalysisGrid, 'Text', '---', 'FontWeight', 'bold');
            app.SlopeValue.Layout.Row = 1; app.SlopeValue.Layout.Column = 2;

            app.R2Label = uilabel(app.AnalysisGrid, 'Text', 'R²:');
            app.R2Label.Layout.Row = 2; app.R2Label.Layout.Column = 1;
            app.R2Value = uilabel(app.AnalysisGrid, 'Text', '---', 'FontWeight', 'bold');
            app.R2Value.Layout.Row = 2; app.R2Value.Layout.Column = 2;

            app.kLabel = uilabel(app.AnalysisGrid, 'Text', 'Permeability (k):');
            app.kLabel.Layout.Row = 3; app.kLabel.Layout.Column = 1;
            app.kValue = uilabel(app.AnalysisGrid, 'Text', '---', 'FontWeight', 'bold');
            app.kValue.Layout.Row = 3; app.kValue.Layout.Column = 2;

            app.CalcPermButton = uibutton(app.AnalysisGrid, 'push', ...
                'Text', 'Calculate & Best Fit', ...
                'BackgroundColor', [0.3 0.7 1], 'FontWeight', 'bold', ...
                'ButtonPushedFcn', @(~,~) app.calculateAndFit());
            app.CalcPermButton.Layout.Row = [4 5]; app.CalcPermButton.Layout.Column = [1 2];

            % --- Bypass Flow Correction ---
            app.BypassPanel = uipanel(app.RightGrid, 'Title', 'Bypass Flow Correction', ...
                'FontWeight', 'bold', 'BorderType', 'line');
            app.BypassPanel.Layout.Row = 2; app.BypassPanel.Layout.Column = 1;

            app.BypassGrid = uigridlayout(app.BypassPanel);
            app.BypassGrid.ColumnWidth = {'fit', '1x'};
            app.BypassGrid.RowHeight   = {20, 22, 28, 28, 28, 28};
            app.BypassGrid.Padding     = [10 8 10 8];
            app.BypassGrid.RowSpacing  = 5;

            app.BypassStatusLabel = uilabel(app.BypassGrid, 'Text', 'No bypass test run', ...
                'FontColor', [0.6 0.6 0.6], 'FontSize', 10, ...
                'HorizontalAlignment', 'center');
            app.BypassStatusLabel.Layout.Row = 1; app.BypassStatusLabel.Layout.Column = [1 2];

            app.BypassSlopeLabel = uilabel(app.BypassGrid, 'Text', 'Bypass Flow:', ...
                'FontSize', 10);
            app.BypassSlopeLabel.Layout.Row = 2; app.BypassSlopeLabel.Layout.Column = 1;
            app.BypassSlopeValue = uilabel(app.BypassGrid, 'Text', '--- g/s', ...
                'FontWeight', 'bold', 'HorizontalAlignment', 'right', 'FontSize', 10);
            app.BypassSlopeValue.Layout.Row = 2; app.BypassSlopeValue.Layout.Column = 2;

            app.RunBlankButton = uibutton(app.BypassGrid, 'push', 'Text', 'Run Bypass Test', ...
                'Enable', 'off', 'BackgroundColor', [0.4 0.6 0.9], 'FontWeight', 'bold', ...
                'ButtonPushedFcn', @(~,~) app.runBlankTest());
            app.RunBlankButton.Layout.Row = 3; app.RunBlankButton.Layout.Column = [1 2];

            app.ClearBlankButton = uibutton(app.BypassGrid, 'push', 'Text', 'Clear Bypass Test', ...
                'Enable', 'off', 'ButtonPushedFcn', @(~,~) app.clearBlankTest());
            app.ClearBlankButton.Layout.Row = 4; app.ClearBlankButton.Layout.Column = [1 2];

            app.ViewBlankDetailsButton = uibutton(app.BypassGrid, 'push', 'Text', 'View Details', ...
                'Enable', 'off', 'FontSize', 10, ...
                'ButtonPushedFcn', @(~,~) app.viewBlankDetails());
            app.ViewBlankDetailsButton.Layout.Row = 5; app.ViewBlankDetailsButton.Layout.Column = [1 2];

            app.ManualBypassField = uieditfield(app.BypassGrid, 'numeric', 'Value', 0, ...
                'Limits', [0 Inf], 'Placeholder', 'Enter g/s');
            app.ManualBypassField.Layout.Row = 6; app.ManualBypassField.Layout.Column = 1;
            
            app.ManualBypassButton = uibutton(app.BypassGrid, 'push', 'Text', 'Manual Set', ...
                'ButtonPushedFcn', @(~,~) app.setManualBypass());
            app.ManualBypassButton.Layout.Row = 6; app.ManualBypassButton.Layout.Column = 2;

            % ============================================================
            % SIDEBAR
            % ============================================================
            app.SidebarPanel = uipanel(app.UIFigure, 'BorderType', 'line', ...
                'BackgroundColor', [0.95 0.95 0.95]);

            app.SidebarGrid = uigridlayout(app.SidebarPanel);
            app.SidebarGrid.ColumnWidth = {'1x'};
            app.SidebarGrid.RowHeight   = {'fit', 'fit', '1x'};
            app.SidebarGrid.Padding     = [10 10 10 10];
            app.SidebarGrid.RowSpacing  = 10;

            % --- Connection ---
            app.ConnectionPanel = uipanel(app.SidebarGrid, 'Title', 'Connection Settings', 'FontWeight', 'bold');
            app.ConnectionPanel.Layout.Row = 1; app.ConnectionPanel.Layout.Column = 1;

            app.ConnectionGrid = uigridlayout(app.ConnectionPanel);
            app.ConnectionGrid.ColumnWidth = {'fit','1x'};
            app.ConnectionGrid.RowHeight   = {22, 22, 28, 22};
            app.ConnectionGrid.Padding     = [10 8 10 8];
            app.ConnectionGrid.RowSpacing  = 6;

            app.PortLabel = uilabel(app.ConnectionGrid, 'Text', 'Port:');
            app.PortLabel.Layout.Row = 1; app.PortLabel.Layout.Column = 1;
            app.PortDropDown = uidropdown(app.ConnectionGrid, 'Items', {'COM1','COM2','COM3'});
            app.PortDropDown.Layout.Row = 1; app.PortDropDown.Layout.Column = 2;

            app.BaudRateLabel = uilabel(app.ConnectionGrid, 'Text', 'Baud Rate:');
            app.BaudRateLabel.Layout.Row = 2; app.BaudRateLabel.Layout.Column = 1;
            app.BaudRateDropDown = uidropdown(app.ConnectionGrid, ...
                'Items', {'9600','19200','38400','57600','115200'}, 'Value', '57600');
            app.BaudRateDropDown.Layout.Row = 2; app.BaudRateDropDown.Layout.Column = 2;

            app.ConnectButton = uibutton(app.ConnectionGrid, 'push', 'Text', 'Connect', ...
                'BackgroundColor', [0.3 0.7 1], ...
                'ButtonPushedFcn', @(~,~) app.connectButtonPushed());
            app.ConnectButton.Layout.Row = 3; app.ConnectButton.Layout.Column = [1 2];

            app.ConnectionStatus = uilabel(app.ConnectionGrid, 'Text', 'Disconnected', ...
                'FontColor', [0.8 0 0], 'HorizontalAlignment', 'center', 'FontWeight', 'bold');
            app.ConnectionStatus.Layout.Row = 4; app.ConnectionStatus.Layout.Column = [1 2];

            % --- Calibration ---
            app.CalibrationPanel = uipanel(app.SidebarGrid, 'Title', 'Scale Calibration', 'FontWeight', 'bold');
            app.CalibrationPanel.Layout.Row = 2; app.CalibrationPanel.Layout.Column = 1;

            app.CalibrationGrid = uigridlayout(app.CalibrationPanel);
            app.CalibrationGrid.ColumnWidth = {'fit','1x','fit'};
            app.CalibrationGrid.RowHeight   = {22, 22, 28, 28, 28, 20};
            app.CalibrationGrid.Padding     = [10 8 10 8];
            app.CalibrationGrid.RowSpacing  = 5;

            app.CalFactorLabel = uilabel(app.CalibrationGrid, 'Text', 'Cal Factor:');
            app.CalFactorLabel.Layout.Row = 1; app.CalFactorLabel.Layout.Column = 1;
            app.CalFactorField = uieditfield(app.CalibrationGrid, 'numeric', ...
                'Value', 3090.5, 'ValueDisplayFormat', '%.2f', 'Editable', 'off');
            app.CalFactorField.Layout.Row = 1; app.CalFactorField.Layout.Column = [2 3];

            app.KnownMassLabel = uilabel(app.CalibrationGrid, 'Text', 'Known Mass:');
            app.KnownMassLabel.Layout.Row = 2; app.KnownMassLabel.Layout.Column = 1;
            app.KnownMassField = uieditfield(app.CalibrationGrid, 'numeric', ...
                'Value', 100, 'Limits', [0.1 10000]);
            app.KnownMassField.Layout.Row = 2; app.KnownMassField.Layout.Column = 2;
            app.KnownMassUnits = uilabel(app.CalibrationGrid, 'Text', 'g');
            app.KnownMassUnits.Layout.Row = 2; app.KnownMassUnits.Layout.Column = 3;

            app.CalibrateButton = uibutton(app.CalibrationGrid, 'push', 'Text', 'Auto-Calibrate', ...
                'Enable', 'off', 'BackgroundColor', [0.2 0.7 0.4], 'FontWeight', 'bold', ...
                'ButtonPushedFcn', @(~,~) app.autoCalibrate());
            app.CalibrateButton.Layout.Row = 4; app.CalibrateButton.Layout.Column = [1 3];

            % app.GetRawButton = uibutton(app.CalibrationGrid, 'push', 'Text', 'Test Raw Reading', ...
            %     'Enable', 'off', 'FontSize', 10, ...
            %     'ButtonPushedFcn', @(~,~) app.testRawReading());
            % app.GetRawButton.Layout.Row = 4; app.GetRawButton.Layout.Column = [1 3];

            app.CalibrationStatus = uilabel(app.CalibrationGrid, 'Text', 'Not calibrated', ...
                'FontColor', [0.6 0.6 0.6], 'HorizontalAlignment', 'center');
            app.CalibrationStatus.Layout.Row = 5; app.CalibrationStatus.Layout.Column = [1 3];

            % --- Constants ---
            app.ConstantsPanel = uipanel(app.SidebarGrid, 'Title', 'Constants', 'FontWeight', 'bold');
            app.ConstantsPanel.Layout.Row = 3; app.ConstantsPanel.Layout.Column = 1;

            % Outer grid: 9 rows
            %   1  rho
            %   2  g
            %   3  Container header row (label | shape | unit)
            %   4  Container dim subpanel
            %   5  Sample header row (label | shape | unit)
            %   6  Sample dim subpanel
            %   7  H
            %   8  L
            %   9  mu
            app.ConstantsGrid = uigridlayout(app.ConstantsPanel);
            app.ConstantsGrid.ColumnWidth = {'fit','1x','fit'};
            app.ConstantsGrid.RowHeight   = {22, 22, 22, 'fit', 20, 'fit', 22, 22, 22};
            app.ConstantsGrid.Padding     = [8 8 8 8];
            app.ConstantsGrid.RowSpacing  = 5;

            % Row 1 — Density
            app.RhoLabel = uilabel(app.ConstantsGrid, 'Text', 'rho:');
            app.RhoLabel.Layout.Row = 1; app.RhoLabel.Layout.Column = 1;
            app.RhoField = uieditfield(app.ConstantsGrid, 'numeric', 'Value', 1000);
            app.RhoField.Layout.Row = 1; app.RhoField.Layout.Column = 2;
            app.RhoUnitDropDown = uidropdown(app.ConstantsGrid, ...
                'Items', {'kg/m³','g/cm³','g/mL','lb/ft³'}, 'Value', 'kg/m³');
            app.RhoUnitDropDown.Layout.Row = 1; app.RhoUnitDropDown.Layout.Column = 3;

            % Row 2 — Gravity
            app.GLabel = uilabel(app.ConstantsGrid, 'Text', 'g:');
            app.GLabel.Layout.Row = 2; app.GLabel.Layout.Column = 1;
            app.GField = uieditfield(app.ConstantsGrid, 'numeric', 'Value', 9.81);
            app.GField.Layout.Row = 2; app.GField.Layout.Column = 2;
            app.GUnitDropDown = uidropdown(app.ConstantsGrid, ...
                'Items', {'m/s²','ft/s²'}, 'Value', 'm/s²');
            app.GUnitDropDown.Layout.Row = 2; app.GUnitDropDown.Layout.Column = 3;

            % Row 3 — Container header (label | shape dropdown | unit dropdown)
            app.ContDimHeaderLabel = uilabel(app.ConstantsGrid, 'Text', 'Container:', ...
                'FontWeight', 'bold', 'FontSize', 10);
            app.ContDimHeaderLabel.Layout.Row = 3; app.ContDimHeaderLabel.Layout.Column = 1;
            app.ContShapeDropDown = uidropdown(app.ConstantsGrid, ...
                'Items', {'Rectangular','Cylindrical'}, 'Value', 'Rectangular', ...
                'ValueChangedFcn', @(~,~) app.updateDimFields());
            app.ContShapeDropDown.Layout.Row = 3; app.ContShapeDropDown.Layout.Column = 2;
            app.ContDimUnitDropDown = uidropdown(app.ConstantsGrid, ...
                'Items', {'m','cm','mm','in','ft'}, 'Value', 'm');
            app.ContDimUnitDropDown.Layout.Row = 3; app.ContDimUnitDropDown.Layout.Column = 3;

            % Row 4 — Container dim subpanel (self-contained, no overlap)
            app.ContDimSubPanel = uipanel(app.ConstantsGrid, 'BorderType', 'none');
            app.ContDimSubPanel.Layout.Row = 4; app.ContDimSubPanel.Layout.Column = [1 3];
            app.ContDimSubGrid = uigridlayout(app.ContDimSubPanel);
            app.ContDimSubGrid.ColumnWidth = {'fit','1x'};
            app.ContDimSubGrid.RowHeight   = {22, 22};
            app.ContDimSubGrid.Padding     = [0 0 0 0];
            app.ContDimSubGrid.RowSpacing  = 4;

            app.ContLenLabel = uilabel(app.ContDimSubGrid, 'Text', '  Length:');
            app.ContLenLabel.Layout.Row = 1; app.ContLenLabel.Layout.Column = 1;
            app.ContLenField = uieditfield(app.ContDimSubGrid, 'numeric', 'Value', 0.01);
            app.ContLenField.Layout.Row = 1; app.ContLenField.Layout.Column = 2;

            app.ContWidLabel = uilabel(app.ContDimSubGrid, 'Text', '  Width:');
            app.ContWidLabel.Layout.Row = 2; app.ContWidLabel.Layout.Column = 1;
            app.ContWidField = uieditfield(app.ContDimSubGrid, 'numeric', 'Value', 0.01);
            app.ContWidField.Layout.Row = 2; app.ContWidField.Layout.Column = 2;

            % Radius fields share the same subpanel rows, hidden by default
            app.ContRadLabel = uilabel(app.ContDimSubGrid, 'Text', '  Radius:', 'Visible', 'off');
            app.ContRadLabel.Layout.Row = 1; app.ContRadLabel.Layout.Column = 1;
            app.ContRadField = uieditfield(app.ContDimSubGrid, 'numeric', 'Value', 0.025, 'Visible', 'off');
            app.ContRadField.Layout.Row = 1; app.ContRadField.Layout.Column = 2;

            % Row 5 — Sample header
            app.SampDimHeaderLabel = uilabel(app.ConstantsGrid, 'Text', 'Sample:', ...
                'FontWeight', 'bold', 'FontSize', 10);
            app.SampDimHeaderLabel.Layout.Row = 5; app.SampDimHeaderLabel.Layout.Column = 1;
            app.SampDimUnitDropDown = uidropdown(app.ConstantsGrid, ...
                'Items', {'m','cm','mm','in','ft'}, 'Value', 'm');
            app.SampDimUnitDropDown.Layout.Row = 5; app.SampDimUnitDropDown.Layout.Column = [2 3];

            % Row 6 — Sample dim subpanel
            app.SampDimSubPanel = uipanel(app.ConstantsGrid, 'BorderType', 'none');
            app.SampDimSubPanel.Layout.Row = 6; app.SampDimSubPanel.Layout.Column = [1 3];
            app.SampDimSubGrid = uigridlayout(app.SampDimSubPanel);
            app.SampDimSubGrid.ColumnWidth = {'fit','1x'};
            app.SampDimSubGrid.RowHeight   = {22, 22};
            app.SampDimSubGrid.Padding     = [0 0 0 0];
            app.SampDimSubGrid.RowSpacing  = 4;

            app.SampLenLabel = uilabel(app.SampDimSubGrid, 'Text', '  Length:');
            app.SampLenLabel.Layout.Row = 1; app.SampLenLabel.Layout.Column = 1;
            app.SampLenField = uieditfield(app.SampDimSubGrid, 'numeric', 'Value', 0.01);
            app.SampLenField.Layout.Row = 1; app.SampLenField.Layout.Column = 2;

            app.SampWidLabel = uilabel(app.SampDimSubGrid, 'Text', '  Width:');
            app.SampWidLabel.Layout.Row = 2; app.SampWidLabel.Layout.Column = 1;
            app.SampWidField = uieditfield(app.SampDimSubGrid, 'numeric', 'Value', 0.01);
            app.SampWidField.Layout.Row = 2; app.SampWidField.Layout.Column = 2;

            app.SampRadLabel = uilabel(app.SampDimSubGrid, 'Text', '  Radius:', 'Visible', 'off');
            app.SampRadLabel.Layout.Row = 1; app.SampRadLabel.Layout.Column = 1;
            app.SampRadField = uieditfield(app.SampDimSubGrid, 'numeric', 'Value', 0.025, 'Visible', 'off');
            app.SampRadField.Layout.Row = 1; app.SampRadField.Layout.Column = 2;

            % Row 7 — Height
            app.HLabel = uilabel(app.ConstantsGrid, 'Text', 'H:');
            app.HLabel.Layout.Row = 7; app.HLabel.Layout.Column = 1;
            app.HField = uieditfield(app.ConstantsGrid, 'numeric', 'Value', 0.1);
            app.HField.Layout.Row = 7; app.HField.Layout.Column = 2;
            app.HUnitDropDown = uidropdown(app.ConstantsGrid, ...
                'Items', {'m','cm','mm','in','ft'}, 'Value', 'm');
            app.HUnitDropDown.Layout.Row = 7; app.HUnitDropDown.Layout.Column = 3;

            % Row 8 — Length
            app.LLabel = uilabel(app.ConstantsGrid, 'Text', 'L:');
            app.LLabel.Layout.Row = 8; app.LLabel.Layout.Column = 1;
            app.LField = uieditfield(app.ConstantsGrid, 'numeric', 'Value', 0.01);
            app.LField.Layout.Row = 8; app.LField.Layout.Column = 2;
            app.LUnitDropDown = uidropdown(app.ConstantsGrid, ...
                'Items', {'m','cm','mm','in','ft'}, 'Value', 'm');
            app.LUnitDropDown.Layout.Row = 8; app.LUnitDropDown.Layout.Column = 3;

            % Row 9 — Viscosity
            app.MuLabel = uilabel(app.ConstantsGrid, 'Text', 'mu:');
            app.MuLabel.Layout.Row = 9; app.MuLabel.Layout.Column = 1;
            app.MuField = uieditfield(app.ConstantsGrid, 'numeric', 'Value', 0.001);
            app.MuField.Layout.Row = 9; app.MuField.Layout.Column = 2;
            app.MuUnitDropDown = uidropdown(app.ConstantsGrid, ...
                'Items', {'Pa·s','mPa·s','cP'}, 'Value', 'Pa·s');
            app.MuUnitDropDown.Layout.Row = 9; app.MuUnitDropDown.Layout.Column = 3;

            % ---- Toggle Sidebar Button ----
            app.ToggleSidebarButton = uibutton(app.UIFigure, 'push', 'Text', '<', ...
                'FontSize', 16, 'FontWeight', 'bold', ...
                'ButtonPushedFcn', @(~,~) app.toggleSidebar());

            app.UIFigure.Visible = 'on';
        end

        function connectButtonPushed(app)
            if strcmp(app.ConnectButton.Text, 'Connect')
                app.connectArduino();
            else
                app.disconnectArduino();
            end
        end

    end

    % ====================================================================
    % APP CREATION AND DELETION
    % ====================================================================
    methods (Access = public)

        function app = ModifiedPermApp
            createComponents(app)
            registerApp(app, app.UIFigure)
            runStartupFcn(app, @startupFcn)
            if nargout == 0
                clear app
            end
        end

        function delete(app)
            if ~isempty(app.Timer) && isvalid(app.Timer)
                stop(app.Timer); delete(app.Timer);
            end
            if ~isempty(app.Arduino)
                try delete(app.Arduino); catch; end
            end
            delete(app.UIFigure)
        end

    end
end