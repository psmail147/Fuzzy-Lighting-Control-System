%% Fuzzy Logic–Based Intelligent Lighting Control System
% Objective: Maintain optimal luminance using fuzzy logic

clear; clc; close all;
%% Setup paths
currentFile = mfilename('fullpath');          
projectRoot = fileparts(fileparts(currentFile)); 
figDir = fullfile(projectRoot, 'figures');     

if ~exist(figDir, 'dir')
    mkdir(figDir);  % Create it if missing
end

%% Create a new Mamdani-type FIS
fis = mamfis('Name', 'LightingControlSystem');

%% ───────────────────────────────
%  INPUT 1: Ambient Light Intensity (Lux)
%  Linguistic terms: Dark, Dim, Moderate, Bright
%  Range: 0–1000 Lux
% ───────────────────────────────
fis = addInput(fis, [0 1000], 'Name', 'AmbientLight');

fis = addMF(fis, 'AmbientLight', 'trapmf', [0 0 150 300], 'Name', 'Dark');
fis = addMF(fis, 'AmbientLight', 'trimf', [200 400 600], 'Name', 'Dim');
fis = addMF(fis, 'AmbientLight', 'trimf', [500 700 900], 'Name', 'Moderate');
fis = addMF(fis, 'AmbientLight', 'trapmf', [800 900 1000 1000], 'Name', 'Bright');

%% ───────────────────────────────
%  INPUT 2: Occupancy Level
%  Linguistic terms: Empty, Few, Many
%  Range: 0–10 (people or motion index)
% ───────────────────────────────
fis = addInput(fis, [0 10], 'Name', 'Occupancy');

fis = addMF(fis, 'Occupancy', 'trapmf', [0 0 1 2], 'Name', 'Empty');
fis = addMF(fis, 'Occupancy', 'trimf', [1 4 7], 'Name', 'Few');
fis = addMF(fis, 'Occupancy', 'trapmf', [6 8 10 10], 'Name', 'Many');

%% ───────────────────────────────
%  INPUT 3: Time of Day
%  Linguistic terms: Morning, Noon, Night
%  Range: 0–24 hours (modeled electronically)
% ───────────────────────────────
fis = addInput(fis, [0 24], 'Name', 'TimeOfDay');

fis = addMF(fis, 'TimeOfDay', 'trapmf', [0 0 7 10], 'Name', 'Morning');
fis = addMF(fis, 'TimeOfDay', 'trimf', [9 12 15], 'Name', 'Noon');
fis = addMF(fis, 'TimeOfDay', 'trapmf', [14 18 24 24], 'Name', 'Night');

%% ───────────────────────────────
%  OUTPUT: Lamp Dimmer Signal (0–100%)
%  Linguistic terms: Off, Low, Medium, High
% ───────────────────────────────
fis = addOutput(fis, [0 100], 'Name', 'LampDimmer');

fis = addMF(fis, 'LampDimmer', 'trapmf', [0 0 10 25], 'Name', 'Off');
fis = addMF(fis, 'LampDimmer', 'trimf', [20 40 60], 'Name', 'Low');
fis = addMF(fis, 'LampDimmer', 'trimf', [50 70 90], 'Name', 'Medium');
fis = addMF(fis, 'LampDimmer', 'trapmf', [80 90 100 100], 'Name', 'High');

%% ───────────────────────────────
%  FUZZY RULE BASE
% ───────────────────────────────
ruleList = [
    1 3 3 4 1 1;  % Dark + Many + Night → High
    1 2 3 4 1 1;  % Dark + Few + Night → High
    1 1 3 2 1 1;  % Dark + Empty + Night → Low

    2 3 3 3 1 1;  % Dim + Many + Night → Medium
    2 2 2 2 1 1;  % Dim + Few + Noon → Low
    2 1 1 1 1 1;  % Dim + Empty + Morning → Off

    3 3 1 2 1 1;  % Moderate + Many + Morning → Low
    3 3 3 3 1 1;  % Moderate + Many + Night → Medium
    3 1 2 1 1 1;  % Moderate + Empty + Noon → Off

    4 3 1 1 1 1;  % Bright + Many + Morning → Off
    4 2 2 1 1 1;  % Bright + Few + Noon → Off
    4 1 3 1 1 1;  % Bright + Empty + Night → Off
];

fis = addRule(fis, ruleList);

%% ───────────────────────────────
%  Display Info and Plots
% ───────────────────────────────
disp(fis)

% Plot membership functions
figure('Name','Ambient Light Intensity'); plotmf(fis,'input',1);
figure('Name','Occupancy Level'); plotmf(fis,'input',2);
figure('Name','Time of Day'); plotmf(fis,'input',3);
figure('Name','Lamp Dimmer Output'); plotmf(fis,'output',1);

% Show rule viewer
figure('Name','Rule Viewer');
ruleview(fis);

%% ───────────────────────────────
%  Example Simulation
% ───────────────────────────────
% Example: Ambient=250 Lux (Dim), Occupancy=5 (Few), Time=20h (Night)
output = evalfis([250 5 20], fis);
fprintf('\nLamp Dimmer Output: %.2f %%\n', output);

%% Plot and save membership functions
fig1 = figure('Name','Ambient Light Intensity');
plotmf(fis,'input',1);
saveas(fig1, fullfile(figDir,'AmbientLight_MF.png'));
savefig(fig1, fullfile(figDir,'AmbientLight_MF.fig'));

fig2 = figure('Name','Occupancy Level');
plotmf(fis,'input',2);
saveas(fig2, fullfile(figDir,'Occupancy_MF.png'));
savefig(fig2, fullfile(figDir,'Occupancy_MF.fig'));

fig3 = figure('Name','Time of Day');
plotmf(fis,'input',3);
saveas(fig3, fullfile(figDir,'TimeOfDay_MF.png'));
savefig(fig3, fullfile(figDir,'TimeOfDay_MF.fig'));

fig4 = figure('Name','Lamp Dimmer Output');
plotmf(fis,'output',1);
saveas(fig4, fullfile(figDir,'LampDimmer_MF.png'));
savefig(fig4, fullfile(figDir,'LampDimmer_MF.fig'));

%% Rule viewer — save snapshot of the GUI figure
fig5 = figure('Name','Rule Viewer');
ruleview(fis);
frame = getframe(fig5); % capture the window as an image
imwrite(frame.cdata, fullfile(figDir,'RuleViewer.png'));
savefig(fig5, fullfile(figDir,'RuleViewer.fig'));

%% Confirm save
disp('✅ All figures saved successfully in the folder "FuzzyLighting_Figures".');

%% ───────────────────────────────
%  SIMULATION OVER TIME  (self-contained)
% ───────────────────────────────
disp('Running time simulation...');

% Create output folder
outFolder = 'FuzzyLighting_Simulation';
if ~exist(outFolder, 'dir')
    mkdir(outFolder);
end

%% Define simulation inputs
dt = 0.5;                  % time step (hours)
time = 0:dt:24;            % simulate 24-hour period
n = numel(time);

% Ambient Light (Lux): bright at noon, dark at night
ambient = 500 + 500 * max(0, sin((time - 6)/24 * 2*pi)); 
ambient = ambient + 50*randn(size(ambient));  % random variation
ambient = max(0, min(1000, ambient));         % clamp range

% Occupancy Level: higher during working hours
occupancy = 3 + 4 * (sin((time - 8)/24 * 2*pi) > 0);
occupancy = occupancy + 0.5*randn(size(occupancy));
occupancy = max(0, min(10, occupancy));       % clamp range

%% Evaluate fuzzy controller
lampOutput = zeros(1, n);
for i = 1:n
    lampOutput(i) = evalfis([ambient(i), occupancy(i), time(i)], fis);
end

%% Plot simulation results
fig = figure('Name','Fuzzy Lighting Simulation','Position',[100 100 1000 700]);

subplot(3,1,1);
plot(time, ambient, 'LineWidth', 1.6);
ylabel('Ambient Light (Lux)');
grid on;
title('Simulated Ambient Light Intensity');

subplot(3,1,2);
plot(time, occupancy, 'LineWidth', 1.6, 'Color', [0.2 0.5 0.9]);
ylabel('Occupancy Level');
grid on;
title('Simulated Occupancy');

subplot(3,1,3);
plot(time, lampOutput, 'LineWidth', 2, 'Color', [0.9 0.3 0.1]);
xlabel('Time of Day (hours)');
ylabel('Lamp Dimmer (%)');
grid on;
title('Fuzzy Controller Output (Lamp Brightness)');

sgtitle('Fuzzy Logic–Based Intelligent Lighting Control System');

%% Save plots
saveas(fig, fullfile(outFolder, 'Lighting_Simulation.png'));
savefig(fig, fullfile(outFolder, 'Lighting_Simulation.fig'));

disp('✅ Simulation complete. Figures saved in folder "FuzzyLighting_Simulation".');

