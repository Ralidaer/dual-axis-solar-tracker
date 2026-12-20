# Dual-Axis Solar Tracker

An Arduino-based, dual-axis solar tracker built to test how panel orientation affects photovoltaic energy production. This repository follows the project from a working prototype to an instrumented setup for comparing fixed, single-axis and dual-axis configurations.

<p align="center">
  <a href="prototype/photos/IMG_20211208_124700.jpg"><img src="docs/images/solar-tracker.jpg" width="240" alt="Assembled solar tracker with a small PV panel mounted above its motorized base"></a>
  <a href="prototype/photos/IMG_20211128_143635.jpg"><img src="docs/images/controller-board.jpg" width="420" alt="Prototype controller PCB wired to the tracker components during assembly"></a>
</p>

https://user-images.githubusercontent.com/92920833/138950048-f2738cb1-5066-4342-91d9-b7f5de5a17e9.mp4

[Download the time-lapse](docs/media/tracker-timelapse.mp4) · [Build photos](prototype/photos/) · [Example power comparison](measurement-system/measurements/2023-08-15/power.png)

## How it works

Four photoresistors sense the difference in light across the panel's horizontal and vertical axes. An Arduino Uno drives a stepper motor for azimuth and a DC motor with a screw mechanism for tilt. A limit switch stops downward tilt at the end of travel.

The original prototype logs panel voltage, temperature and average photoresistor voltage to microSD. The later measurement system uses an INA226 to measure panel voltage and current, records calculated power, and adds datasets for comparing tracking configurations.

## Results

Energy harvested by two identical panels running side by side, integrated over each day's recording window by [`run_daily_analysis.m`](measurement-system/analysis/run_daily_analysis.m):

| Date | Configuration A | Configuration B | Energy A | Energy B | Gain |
| --- | --- | --- | ---: | ---: | ---: |
| 2023-08-15 | Dual-axis tracking | Fixed, 15° tilt | 13.05 Wh | 10.65 Wh | +22.5% |
| 2023-08-18 | Azimuth tracking | Fixed, 15° tilt | 7.36 Wh | 6.25 Wh | +17.8% |
| 2023-08-20 | Azimuth tracking | Fixed, 15° tilt | 6.17 Wh | 5.76 Wh | +7.0% |
| 2023-08-22 | Azimuth tracking | Fixed, 15° tilt | 9.00 Wh | 5.76 Wh | +56.3% |
| 2023-08-24 | Tilt tracking | Fixed, 15° tilt | 8.09 Wh | 7.02 Wh | +15.2% |
| 2023-08-27 | Dual-axis, black panel | Dual-axis, green panel | 6.48 Wh | 6.21 Wh | +4.4% |
| 2023-08-29 | Dual-axis tracking | Azimuth tracking | 12.92 Wh | 7.78 Wh | +66.1% |

Weather varied between days, so compare configurations within a single day, not across days.

## Repository layout

| | Prototype (2021) | Measurement system (2023) |
| --- | --- | --- |
| Firmware | [`solar_tracker_prototype.ino`](prototype/firmware/solar_tracker_prototype/solar_tracker_prototype.ino) | [`solar_tracker_logger.ino`](measurement-system/firmware/solar_tracker_logger/solar_tracker_logger.ino) |
| Hardware | [Solid Edge CAD](prototype/hardware/cad/) · [KiCad and Gerbers](prototype/hardware/pcb/) · [Schematic](prototype/hardware/pcb/schematic.png) | [KiCad and Gerbers](measurement-system/hardware/pcb/) · [Schematic](measurement-system/hardware/pcb/schematic.png) |
| Measurements | [Daily logs](prototype/measurements/) · [Panel voltage plot](prototype/measurements/panel-voltage.png) | [Daily logs and plots](measurement-system/measurements/) · [`measurements.mat`](measurement-system/measurements/measurements.mat) |
| Analysis | [`plot_panel_voltage.m`](prototype/analysis/plot_panel_voltage.m) | [`run_daily_analysis.m`](measurement-system/analysis/run_daily_analysis.m) |
| Modelling | [Monthly energy simulation](prototype/simulation/) | [PV module model](measurement-system/simulation/) · [PV cell I-V characterization](measurement-system/cell-characterization/) |

## Working with the files

- **Firmware:** Open the sketch for your hardware revision in Arduino IDE and select **Arduino Uno**.
  - Both sketches use `Stepper`, `OneWire`, `DallasTemperature` and `SPI`. The prototype also needs `SD`. Logger needs `INA226` ([Rob Tillaart](https://github.com/RobTillaart/INA226)) and `SdFat`.
  - Both sketches write a CSV log named `data.txt` to the microSD card.
  - The two hardware revisions are wired differently. Check the pin definitions at the top of each sketch against the matching schematic before uploading.
- **PCB and mechanics:**
  - Open the `kicad/` project of the matching PCB revision in KiCad, or use the `gerber/` folder for fabrication.
  - The prototype Solid Edge assembly references three third-party models that are not included: the SKF 6005-2RSH bearing, the 28BYJ-48 stepper and a CDS photoresistor. To load the full assembly, get or model compatible parts and relink them in Solid Edge.
- **Analysis:** The MATLAB scripts also run in GNU Octave. Each script loads its own data, so you can run it from any folder. Set `SAVE_FIGURES` (`SAVE_FIGURE` in single-figure scripts) to `true` to regenerate the PNG files stored next to the data.
  - [`run_daily_analysis.m`](measurement-system/analysis/run_daily_analysis.m) plots voltage, current, power, photoresistor voltage and temperature for each day and prints the energy table above. It reads the cleaned dataset in `measurements.mat`. The dated folders hold the raw logs.
  - [`plot_panel_voltage.m`](prototype/analysis/plot_panel_voltage.m) compares smoothed panel voltage for dual-axis tracking, azimuth tracking and a fixed panel. The logs in `prototype/measurements/` are cleaned copies. The untrimmed originals are in `raw/`, and early test logs are in `trial-runs/`.
  - [`plot_simulated_iv_curves.m`](measurement-system/simulation/plot_simulated_iv_curves.m) uses the results of `pv_module.slx` when they are in the MATLAB workspace. Otherwise it solves the same single-diode model with `pv_module_iv.m`.
- **Log format:** The logs were recorded with earlier firmware versions, so their header lines are in Polish.

## Publications
| Stage | Report | Presentation |
| --- | --- | --- |
| Prototype (2022) | [Engineering thesis](docs/publications/prototype-engineering-thesis.pdf) | [Slides](docs/publications/prototype-presentation.pdf) |
| Measurement system (2023) | [Master's thesis](docs/publications/measurement-system-master-thesis.pdf) | [Slides](docs/publications/measurement-system-presentation.pdf) |

## Author and license

Wojciech Chruściel (Ralidaer). The original firmware and engineering designs are licensed under the [MIT License](LICENSE). The theses, presentations and any third-party material are outside the scope of that license.
