function energy = energy_wh(powerMw, durationHours)
% Integrates evenly sampled power [mW] over the recording window using the
% trapezoidal rule and returns energy in Wh.
  sampleStepHours = durationHours / numel(powerMw);
  energy = trapz(powerMw) * sampleStepHours / 1000;
end
