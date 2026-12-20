function energyWh = plot_daily_comparison(dayData, day, outputDir)
% Plots voltage, current, power, photoresistor voltage and temperature for two
% configurations measured on the same day. Returns the energy of both series in Wh.
%
% dayData   - one day from measurements.mat
% day       - struct with fields date, hours, configs and ylim
% outputDir - folder for exported PNGs, or '' to skip exporting

  dateLabel = datestr(datenum(day.date, 'yyyy-mm-dd'), 'dd.mm.yyyy');
  series = cellfun(@(name) dayData.(name), day.configs, 'UniformOutput', false);
  legendLabels = cellfun(@configuration_label, day.configs, 'UniformOutput', false);
  for s = 1:numel(series)
    series{s}.power_mw = series{s}.voltage_v .* series{s}.current_ma;
  end

  quantities = {
    'voltage',       'voltage_v',       'PV cell voltage [V]',             'PV cell voltage'
    'current',       'current_ma',      'Load current [mA]',               'Load current (22 \Omega load)'
    'power',         'power_mw',        'Load power [mW]',                 'Load power (22 \Omega load)'
    'photoresistor', 'photoresistor_v', 'Mean photoresistor voltage [V]',  'Mean photoresistor voltage'
  };
  colors = {'r', 'b'};

  for q = 1:size(quantities, 1)
    [name, field, yLabel, titleText] = quantities{q, :};
    available = cellfun(@(s) isfield(s, field), series);
    if ~any(available)
      continue;
    end

    fig = new_figure();
    for s = find(available)
      plot(time_axis(day.hours, numel(series{s}.(field))), series{s}.(field), colors{s});
      hold on;
    end
    hold off;
    format_axes(day, name, [0 inf]);
    ylabel(yLabel);
    title(sprintf('%s, %s', titleText, dateLabel));
    legend(legendLabels(available), 'Location', 'southoutside', 'Orientation', 'horizontal');
    export_figure(fig, outputDir, name);
  end

  fig = new_figure();
  plot(time_axis(day.hours, numel(dayData.temperature_c)), dayData.temperature_c, 'r');
  format_axes(day, 'temperature', [0 50]);
  ylabel('Temperature [\circC]');
  title(sprintf('Panel temperature, %s', dateLabel));
  export_figure(fig, outputDir, 'temperature');

  durationHours = diff(day.hours);
  energyWh = cellfun(@(s) energy_wh(s.power_mw, durationHours), series);
end

function fig = new_figure()
  fig = figure('Visible', 'off');
end

function t = time_axis(hours, sampleCount)
  % Samples were logged at a constant rate, so they are spread evenly over the recording window.
  t = linspace(hours(1), hours(2), sampleCount)';
end

function format_axes(day, name, defaultYLim)
  grid on;
  grid minor;
  xlim(day.hours);
  tickStep = 1 + (diff(day.hours) > 10);
  ticks = ceil(day.hours(1)):tickStep:floor(day.hours(2));
  set(gca, 'XTick', ticks, 'XTickLabel', arrayfun(@(h) sprintf('%02d:00', h), ticks, 'UniformOutput', false));
  xlabel('Time [hh:mm]');
  if isfield(day.ylim, name)
    ylim(day.ylim.(name));
  else
    ylim(defaultYLim);
  end
end

function export_figure(fig, outputDir, name)
  if isempty(outputDir)
    set(fig, 'Visible', 'on');
    return;
  end
  print(fig, fullfile(outputDir, [name '.png']), '-dpng', '-r150');
  close(fig);
end
