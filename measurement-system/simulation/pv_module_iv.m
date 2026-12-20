function [voltage, current] = pv_module_iv(irradiance, numPoints)
% PV_MODULE_IV  I-V curve of the PV module used in pv_module.slx at 25 °C.
%
%   [voltage, current] = pv_module_iv(irradiance) solves the single-diode model
%   with the parameters of the Simscape "PV Array" block in pv_module.slx
%   (60 cells, Voc = 36.24 V, Isc = 8.04 A, Pmax = 225 W) for the given
%   irradiance in W/m^2. Voltage is in V, current in A.

  if nargin < 2
    numPoints = 400;
  end

  CELLS = 60;
  LIGHT_CURRENT_STC = 8.0514;    % IL [A] at 1000 W/m^2
  SATURATION_CURRENT = 2.9113e-10; % I0 [A]
  IDEALITY_FACTOR = 0.97916;
  SERIES_RESISTANCE = 0.19316;   % Rs [ohm]
  SHUNT_RESISTANCE = 136.1893;   % Rsh [ohm]
  BOLTZMANN = 1.380649e-23;
  ELECTRON_CHARGE = 1.602176634e-19;
  temperatureK = 273.15 + 25;

  thermalVoltage = CELLS * IDEALITY_FACTOR * BOLTZMANN * temperatureK / ELECTRON_CHARGE;
  lightCurrent = LIGHT_CURRENT_STC * irradiance / 1000;

  diodeEquation = @(v, i) lightCurrent ...
      - SATURATION_CURRENT * (exp((v + i * SERIES_RESISTANCE) / thermalVoltage) - 1) ...
      - (v + i * SERIES_RESISTANCE) / SHUNT_RESISTANCE - i;

  openCircuitVoltage = fzero(@(v) diodeEquation(v, 0), [0 2 * CELLS]);
  voltage = linspace(0, openCircuitVoltage, numPoints)';
  current = zeros(numPoints, 1);
  for k = 1:numPoints
    current(k) = fzero(@(i) diodeEquation(voltage(k), i), [-1, lightCurrent + 1]);
  end
end
