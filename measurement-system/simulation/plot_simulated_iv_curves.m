% Plots I-V and P-V curves of the simulated PV module for several irradiance levels
% and marks the maximum power point (MPP) of each curve.
%
% If Simulink results out1000, out700 and out150 (each with fields napiecie and
% natezenie, as logged by pv_module.slx) are present in the workspace, they are
% used. Otherwise the curves are computed with pv_module_iv, which solves the same
% single-diode model, so the script also runs in GNU Octave.
%
% Set SAVE_FIGURES to true to export iv-curves.png and pv-curves.png.

SAVE_FIGURES = false;
IRRADIANCES = [1000 700 150];  % W/m^2

scriptDir = fileparts(mfilename('fullpath'));
numCurves = numel(IRRADIANCES);
voltages = cell(1, numCurves);
currents = cell(1, numCurves);
for k = 1:numCurves
  simulinkOutput = sprintf('out%d', IRRADIANCES(k));
  if exist(simulinkOutput, 'var')
    result = eval(simulinkOutput);
    voltages{k} = result.napiecie;
    currents{k} = result.natezenie;
  else
    [voltages{k}, currents{k}] = pv_module_iv(IRRADIANCES(k));
  end
end
legendLabels = arrayfun(@(s) sprintf('Irradiance %d W/m^2', s), IRRADIANCES, 'UniformOutput', false);

ivFigure = figure('Visible', 'off');
hold on;
for k = 1:numCurves
  plot(voltages{k}, currents{k}, 'LineWidth', 1);
end
for k = 1:numCurves
  [maxPower, mppIndex] = max(voltages{k} .* currents{k});
  mppVoltage = voltages{k}(mppIndex);
  mppCurrent = currents{k}(mppIndex);
  fprintf('%4d W/m^2: MPP %.1f W at %.2f V, %.2f A\n', IRRADIANCES(k), maxPower, mppVoltage, mppCurrent);
  plot([0 mppVoltage], [mppCurrent mppCurrent], '--k', [mppVoltage mppVoltage], [0 mppCurrent], '--k', ...
       'HandleVisibility', 'off');
  plot(mppVoltage, mppCurrent, '.k', 'MarkerSize', 16, 'HandleVisibility', 'off');
  text(mppVoltage - 0.5, mppCurrent - 0.1, sprintf('MPP %.1f W (%.2f V, %.2f A)', maxPower, mppVoltage, mppCurrent), ...
       'HorizontalAlignment', 'right', 'VerticalAlignment', 'top');
end
hold off;
grid on;
grid minor;
xlim([0 40]);
ylim([0 9]);
xlabel('PV module voltage [V]');
ylabel('Current [A]');
title('Simulated I-V curves of the PV module');
legend(legendLabels, 'Location', 'southoutside', 'Orientation', 'horizontal');

pvFigure = figure('Visible', 'off');
hold on;
for k = 1:numCurves
  plot(voltages{k}, voltages{k} .* currents{k}, 'LineWidth', 1);
end
hold off;
grid on;
grid minor;
xlim([0 40]);
ylim([0 250]);
xlabel('PV module voltage [V]');
ylabel('Power [W]');
title('Simulated P-V curves of the PV module');
legend(legendLabels, 'Location', 'northwest');

if SAVE_FIGURES
  print(ivFigure, fullfile(scriptDir, 'iv-curves.png'), '-dpng', '-r150');
  print(pvFigure, fullfile(scriptDir, 'pv-curves.png'), '-dpng', '-r150');
  close([ivFigure pvFigure]);
else
  set([ivFigure pvFigure], 'Visible', 'on');
end
