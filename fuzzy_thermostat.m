%% Fuzzy Temperature Control System
% This script creates a fuzzy thermostat using MATLAB's Fuzzy Logic Toolbox.
% The system controls heating/cooling power based on:
% 1) Temperature deviation from setpoint
% 2) Rate of temperature change

clc; clear; close all;

%% Setup paths
currentFile = mfilename('fullpath');          
projectRoot = fileparts(fileparts(currentFile)); 
figDir = fullfile(projectRoot, 'figures');     

if ~exist(figDir, 'dir')
    mkdir(figDir);  % Create it if missing
end
%% Create a new Mamdani-type FIS
fis = mamfis('Name','TemperatureControlSystem');

%% INPUT 1: Temperature Deviation (°C)
% Range: -10 (very cold) to +10 (very hot)
fis = addInput(fis, [-10 10], 'Name', 'TempDeviation');

fis = addMF(fis, 'TempDeviation', 'trimf', [-10 -10 0], 'Name', 'Cold');
fis = addMF(fis, 'TempDeviation', 'trimf', [-5 0 5],  'Name', 'Warm');
fis = addMF(fis, 'TempDeviation', 'trimf', [0 10 10], 'Name', 'Hot');


%% INPUT 2: Rate of Change (°C/min)
% Negative means cooling, positive means heating
fis = addInput(fis, [-5 5], 'Name', 'RateOfChange');

fis = addMF(fis, 'RateOfChange', 'trimf', [-5 -5 0], 'Name', 'Cooling');
fis = addMF(fis, 'RateOfChange', 'trimf', [-2 0 2],  'Name', 'Stable');
fis = addMF(fis, 'RateOfChange', 'trimf', [0 5 5],   'Name', 'Heating');

%% OUTPUT: Power Adjustment (%)
% Negative → cooling power, Positive → heating power
fis = addOutput(fis, [-100 100], 'Name', 'Power');

fis = addMF(fis, 'Power', 'trimf', [-100 -100 0], 'Name', 'Cool');
fis = addMF(fis, 'Power', 'trimf', [-50 0 50],    'Name', 'Maintain');
fis = addMF(fis, 'Power', 'trimf', [0 100 100],   'Name', 'Heat');

%% RULE BASE
% Rules are expressed as: [TempDeviation  RateOfChange  Power  Weight  Connection]
ruleList = [
    1 1 3 1 1;  % IF TempDeviation is Cold AND RateOfChange is Cooling THEN Power is Heat
    1 2 3 1 1;  % IF Cold & Stable → Heat
    1 3 2 1 1;  % IF Cold & Heating → Maintain
    2 1 3 1 1;  % IF Warm & Cooling → Heat
    2 2 2 1 1;  % IF Warm & Stable → Maintain
    2 3 1 1 1;  % IF Warm & Heating → Cool
    3 1 2 1 1;  % IF Hot & Cooling → Maintain
    3 2 1 1 1;  % IF Hot & Stable → Cool
    3 3 1 1 1;  % IF Hot & Heating → Cool
];

fis = addRule(fis, ruleList);

%% Display Information
showrule(fis)

%% Visualize MFs
figure('Name','Input and Output Membership Functions');
subplot(3,1,1); plotmf(fis,'input',1); title('Temperature Deviation');
subplot(3,1,2); plotmf(fis,'input',2); title('Rate of Change');
subplot(3,1,3); plotmf(fis,'output',1); title('Power');

%% Test the FIS
% Example: temperature is slightly cold (-3°C deviation) and stable (0°C/min)
inputTest = [-3 0];
output = evalfis(fis, inputTest);
fprintf('For input [TempDeviation = %.1f, RateOfChange = %.1f], Power = %.2f%%\n', ...
    inputTest(1), inputTest(2), output);

%% Surface View
figure('Name','Control Surface');
gensurf(fis);
title('Fuzzy Thermostat Control Surface');
saveas(gcf, fullfile(figDir, 'fuzzy_surface.png'));


%  DYNAMIC SIMULATION: Temperature Regulation Over Time

disp('Starting dynamic fuzzy control simulation...');

% Parameters
T_setpoint = 22;      % Target room temperature (°C)
T_current = 16;       % Starting temperature (°C)
dt = 1;               % Time step in minutes
sim_time = 60;        % Total simulation time in minutes
k = 0.5;              % Responsiveness constant (temperature change per power%)

% Initialize storage
time = 0:dt:sim_time;
T_record = zeros(size(time));
Power_record = zeros(size(time));

for i = 1:length(time)
    
    % Compute deviation and estimated rate of change
    TempDeviation = T_current - T_setpoint;
    if i == 1
        RateOfChange = 0;
    else
        RateOfChange = (T_current - T_record(i-1)) / dt;
    end

    % Fuzzy inference
    Power = evalfis(fis, [TempDeviation, RateOfChange]);

    % Update temperature
    T_next = T_current + k * (Power/100) * dt;

    % Store
    T_record(i) = T_current;
    Power_record(i) = Power;

    % Update for next loop
    T_current = T_next;
end

% Plot temperature evolution
figure('Name','Temperature vs Time');
subplot(2,1,1)
plot(time, T_record, 'LineWidth', 2);
xlabel('Time (min)');
ylabel('Temperature (°C)');
title('Room Temperature Over Time');
grid on;

% Plot fuzzy power output
subplot(2,1,2)
plot(time, Power_record, 'LineWidth', 2);
xlabel('Time (min)');
ylabel('Fuzzy Power Output (%)');
title('Fuzzy Control Output Over Time');
grid on;

saveas(gcf, fullfile(figDir, 'simulation_result.png'));

disp('Simulation complete.');

% Save Figures
fig1 = figure('Name','TempDeviation');
plotmf(fis,'input',1);
saveas(fig1, fullfile(figDir,'TempDeviation_MF.png'));
savefig(fig1, fullfile(figDir,'TempDeviation_MF.fig'));

fig2 = figure('Name','RateOfChange');
plotmf(fis,'input',2);
saveas(fig2, fullfile(figDir,'RateOfChange_MF.png'));
savefig(fig2, fullfile(figDir,'RateOfChange_MF.fig'));

fig3 = figure('Name','Power');
plotmf(fis,'output',1);
saveas(fig3, fullfile(figDir,'Power_MF.png'));
savefig(fig3, fullfile(figDir,'Power_MF.fig'));

% Rule viewer — save snapshot of the GUI figure
fig5 = figure('Name','Rule Viewer');
ruleview(fis);
frame = getframe(fig5); % capture the window as an image
imwrite(frame.cdata, fullfile(figDir,'Temp_RuleViewer.png'));
savefig(fig5, fullfile(figDir,'Temp_RuleViewer.fig'));

