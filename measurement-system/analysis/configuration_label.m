function label = configuration_label(name)
% Human-readable description of a tracker configuration stored in measurements.mat.
  switch name
    case 'dual_axis'
      label = 'Dual-axis tracking';
    case 'fixed'
      label = 'Fixed, south-facing, 15° tilt';
    case 'azimuth_tracking'
      label = 'Azimuth tracking, 15° tilt';
    case 'tilt_tracking'
      label = 'Tilt tracking, south-facing';
    case 'dual_axis_black_panel'
      label = 'Dual-axis tracking, black panel';
    case 'dual_axis_green_panel'
      label = 'Dual-axis tracking, green panel';
    otherwise
      error('Unknown configuration: %s', name);
  end
end
