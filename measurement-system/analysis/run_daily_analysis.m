% Plots daily measurements and compares the energy harvested by two tracker
% configurations recorded side by side on the same day.
%
% Set SAVE_FIGURES to true to export PNGs to measurements/<date>/.

SAVE_FIGURES = false;

scriptDir = fileparts(mfilename('fullpath'));
data = load(fullfile(scriptDir, '..', 'measurements', 'measurements.mat'));
measurements = data.measurements;

% Each entry: date, recording window [start end] in hours, compared configurations
% and optional y-axis limits per quantity.
days = {
  struct('date', '2023-08-15', 'hours', [8 20],   'configs', {{'dual_axis', 'fixed'}}, 'ylim', struct())
  struct('date', '2023-08-18', 'hours', [8 18],   'configs', {{'azimuth_tracking', 'fixed'}}, 'ylim', struct('power', [0 1850]))
  struct('date', '2023-08-20', 'hours', [8 16],   'configs', {{'azimuth_tracking', 'fixed'}}, 'ylim', struct('photoresistor', [0 4], 'temperature', [0 100]))
  struct('date', '2023-08-22', 'hours', [8 20],   'configs', {{'azimuth_tracking', 'fixed'}}, 'ylim', struct())
  struct('date', '2023-08-24', 'hours', [7.5 20], 'configs', {{'tilt_tracking', 'fixed'}}, 'ylim', struct('voltage', [0 8], 'current', [0 350], 'power', [0 2050]))
  struct('date', '2023-08-27', 'hours', [10 20],  'configs', {{'dual_axis_black_panel', 'dual_axis_green_panel'}}, 'ylim', struct())
  struct('date', '2023-08-29', 'hours', [8 19.5], 'configs', {{'dual_axis', 'azimuth_tracking'}}, 'ylim', struct())
};

% fprintf widths count bytes, so labels with "°" are padded by character count.
pad_label = @(label, width) [label, repmat(' ', 1, max(width - numel(regexp(label, '.', 'match')), 0))];

fprintf('%-10s  %-38s %10s  %-38s %10s  %8s\n', 'Date', 'Configuration A', 'Energy A', ...
        'Configuration B', 'Energy B', 'A vs B');
for k = 1:numel(days)
  day = days{k};
  dayData = measurements.(['day_' strrep(day.date, '-', '_')]);

  outputDir = '';
  if SAVE_FIGURES
    outputDir = fullfile(scriptDir, '..', 'measurements', day.date);
  end
  energy = plot_daily_comparison(dayData, day, outputDir);

  fprintf('%-10s  %s %7.3f Wh  %s %7.3f Wh  %+7.2f%%\n', day.date, ...
          pad_label(configuration_label(day.configs{1}), 38), energy(1), ...
          pad_label(configuration_label(day.configs{2}), 38), energy(2), ...
          (energy(1) - energy(2)) / energy(2) * 100);
end
