% Compares smoothed daily panel voltage of the prototype in three operating modes.
%
% Set SAVE_FIGURE to true to export the plot to measurements/panel-voltage.png.

SAVE_FIGURE = false;
POLYNOMIAL_ORDER = 20;
HEADER_LINES = 5;
PANEL_VOLTAGE_COLUMN = 4;

scriptDir = fileparts(mfilename('fullpath'));
measurementDir = fullfile(scriptDir, '..', 'measurements');

% Each entry: log file, recording window [start end] in hours, legend label.
series = {
  '2021-10-09.txt', [7.5 17 + 22/60], 'Dual-axis tracking, 09.10.2021'
  '2021-10-03.txt', [7.25 17.75],     'Azimuth tracking, 35° tilt, 03.10.2021'
  '2021-10-04.txt', [7.5 17 + 33/60], 'Fixed, south-facing, 35° tilt, 04.10.2021'
};

fig = figure('Visible', 'off');
for k = 1:size(series, 1)
  [fileName, hours, ~] = series{k, :};
  data = dlmread(fullfile(measurementDir, fileName), ',', HEADER_LINES, 0);
  panelVoltage = data(:, PANEL_VOLTAGE_COLUMN);
  sampleIndex = (1:numel(panelVoltage))';
  % Centered polynomial fit smooths out short cloud shadows and tracker movements.
  [p, S, mu] = polyfit(sampleIndex, panelVoltage, POLYNOMIAL_ORDER);
  plot(linspace(hours(1), hours(2), numel(panelVoltage)), polyval(p, sampleIndex, S, mu), 'LineWidth', 1);
  hold on;
end
hold off;

grid on;
grid minor;
xlim([7 18]);
ylim([8.5 11]);
set(gca, 'XTick', 7:18, 'XTickLabel', arrayfun(@(h) sprintf('%02d:00', h), 7:18, 'UniformOutput', false));
xlabel('Time [hh:mm]');
ylabel('Panel voltage [V]');
title('Smoothed daily panel voltage');
legend(series(:, 3), 'Location', 'southoutside');

if SAVE_FIGURE
  print(fig, fullfile(measurementDir, 'panel-voltage.png'), '-dpng', '-r150');
  close(fig);
else
  set(fig, 'Visible', 'on');
end
