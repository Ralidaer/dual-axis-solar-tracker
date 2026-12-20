% Simulated monthly energy production of a PV system in four mounting configurations.
%
% Set SAVE_FIGURE to true to export the plot to monthly-energy.png.

SAVE_FIGURE = false;

fixed         = [290.44, 451.1, 806.47, 1158.03, 1273.2, 1309.59, 1332.59, 1286.71, 1063.35, 794.74, 375.18, 283.32];
verticalAxis  = [347.38, 540.27, 994.48, 1481.5, 1686.84, 1775.1, 1768.17, 1672.83, 1354.68, 983.2, 457.01, 343.47];
inclinedAxis  = [334.47, 534.63, 1003.97, 1498.91, 1693.57, 1768.44, 1767.83, 1688.96, 1367.68, 974.23, 442.24, 324.06];
dualAxis      = [356.08, 546.25, 1004.08, 1505.0, 1731.88, 1834.7, 1819.79, 1704.32, 1372.56, 1000.94, 470.25, 358.02];

fig = figure('Visible', 'off');
bar(1:12, [fixed; verticalAxis; inclinedAxis; dualAxis]');
set(gca, 'XTick', 1:12, 'XTickLabel', {'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'});
ylabel('Monthly energy production [kWh]');
title('Simulated monthly energy production');
grid on;
grid minor;
xlim([0.5 12.5]);
ylim([0 2000]);
legend({'Fixed, optimal 38° tilt', 'Vertical-axis tracking', 'Inclined-axis tracking', 'Dual-axis tracking'}, ...
       'Location', 'southoutside', 'NumColumns', 2);

annual = sum([fixed; verticalAxis; inclinedAxis; dualAxis], 2);
fprintf('Annual energy [kWh]: fixed %.0f, vertical axis %.0f (%+.1f%%), inclined axis %.0f (%+.1f%%), dual axis %.0f (%+.1f%%)\n', ...
        annual(1), annual(2), (annual(2) / annual(1) - 1) * 100, annual(3), (annual(3) / annual(1) - 1) * 100, ...
        annual(4), (annual(4) / annual(1) - 1) * 100);

if SAVE_FIGURE
  print(fig, fullfile(fileparts(mfilename('fullpath')), 'monthly-energy.png'), '-dpng', '-r150');
  close(fig);
else
  set(fig, 'Visible', 'on');
end
