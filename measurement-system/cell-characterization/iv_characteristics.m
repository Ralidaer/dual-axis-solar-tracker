% Plots the I-V and P-V characteristics of the tested PV cells and marks the
% maximum power point (MPP). Cells were measured in a closed box under a 125 W lamp.
%
% Set SAVE_FIGURES to true to export one PNG per cell next to this script.

SAVE_FIGURES = false;

scriptDir = fileparts(mfilename('fullpath'));
data = load(fullfile(scriptDir, 'iv-curves.mat'));
cells = data.cells;

for k = 1:numel(cells)
  pvCell = cells(k);
  power = pvCell.voltage_v .* pvCell.current_ma;
  [maxPower, mppIndex] = max(power);
  mppVoltage = pvCell.voltage_v(mppIndex);
  mppCurrent = pvCell.current_ma(mppIndex);
  fprintf('%s: MPP %.2f mW at %.2f V, %.2f mA\n', pvCell.name, maxPower, mppVoltage, mppCurrent);

  fig = figure('Visible', 'off');
  [ax, currentLine, powerLine] = plotyy(pvCell.voltage_v, pvCell.current_ma, pvCell.voltage_v, power);
  set(currentLine, 'Color', 'r', 'LineWidth', 1);
  set(powerLine, 'Color', 'b', 'LineWidth', 1);
  set(ax(1), 'YColor', 'r', 'XLim', [0 6.5], 'YLim', [0 15], 'YTick', 0:15);
  set(ax(2), 'YColor', 'b', 'XLim', [0 6.5], 'YLim', [0 60]);
  ylabel(ax(1), 'Current I [mA]');
  ylabel(ax(2), 'Power P [mW]');
  xlabel(ax(1), 'Voltage U [V]');
  title(ax(1), sprintf('I-V characteristic, %s', pvCell.name));
  grid(ax(1), 'on');

  hold(ax(1), 'on');
  plot(ax(1), [mppVoltage mppVoltage], [0 mppCurrent], '--k', [0 mppVoltage], [mppCurrent mppCurrent], '--k');
  plot(ax(1), mppVoltage, mppCurrent, '.r', 'MarkerSize', 12);
  text(ax(1), 0.2, mppCurrent + 0.15, sprintf('I = %.2f mA', mppCurrent), 'VerticalAlignment', 'bottom');
  text(ax(1), mppVoltage - 0.15, 0.5, sprintf('U = %.2f V', mppVoltage), 'Rotation', 90);
  hold(ax(2), 'on');
  plot(ax(2), mppVoltage, maxPower, '.b', 'MarkerSize', 12);
  text(ax(2), mppVoltage, maxPower + 1, sprintf('MPP %.1f mW', maxPower), 'VerticalAlignment', 'bottom', 'HorizontalAlignment', 'center');

  if SAVE_FIGURES
    print(fig, fullfile(scriptDir, sprintf('pv-cell-%d.png', k)), '-dpng', '-r150');
    close(fig);
  else
    set(fig, 'Visible', 'on');
  end
end
