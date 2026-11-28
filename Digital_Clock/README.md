# Digital Clock on Basys 3 (Verilog HDL)

Four-mode digital clock for the **Digilent Basys 3 (Artix-7 XC7A35T)** board.
Course project - Digital Electronic Circuits (EC2L103), IIT Bhubaneswar.

| Team member | Roll number |
|---|---|
| Chemitiganti Siva Sai | 25EC01002 |
| Abhay Chaudhary | 25EC01001 |

## Features
- **Mode 00 - Clock + Calendar:** HH:MM, MM:SS, DD:MM, YYYY views; leap years; 24 h / 12 h (PM dot)
- **Mode 01 - Alarm:** set time, arm switch, remaining-time view, **5-minute snooze**, stop
- **Mode 10 - Stopwatch:** 1/100 s, start/stop/reset, **4 stored laps** with lap viewer
- **Mode 11 - Countdown timer:** up to 99:59:59, pause/restore, **LED countdown bar** in the last 16 s
- Extras: hourly chime, 4-level display brightness, buzzer output (Pmod JA1), all LEDs flash on alert
- Every mode keeps running in the background while another mode is displayed

## Controls
| Switch | Meaning |
|---|---|
| SW15:14 | Mode: 00 Clock, 01 Alarm, 10 Stopwatch, 11 Timer |
| SW13:12 | View (depends on mode, see below) |
| SW11 | 12-hour format |
| SW10:9 | Brightness (00 = brightest) |
| SW5 | Hourly chime on |
| SW4 | Alarm armed |
| SW3:1 | Field select (edit) / lap number (stopwatch) |
| SW0 | SET (edit) switch |

| Mode | BTNU / BTND | BTNC | BTNL | BTNR | SW13:12 view |
|---|---|---|---|---|---|
| Clock | +1 / -1 field (SW0=1). Field: 0 hour, 1 min, 2 day, 3 month, 4 year, 5 seconds->00 | - | - | - | 00 HH:MM, 01 MM:SS, 10 DD:MM, 11 YYYY |
| Alarm | +1 / -1 (SW3:1=0 hour, else minute) | stop (when ringing) | snooze 5 min (when ringing) | - | 00 alarm, 01 now, 10 remaining |
| Stopwatch | - | start / stop | save lap | reset | 00 SS.CC, 01 MM:SS, 10 lap SS.CC, 11 lap MM:SS |
| Timer | +1 / -1 (SW3:1: 0 h, 1 min, 2 s) | start / pause, clear alert | restore preset | clear | SW12: 0 MM:SS, 1 HH:MM |

Power-up state: 01/01/2026 00:00:00, alarm 07:00, mode = SW15:14.

## Run on the board (Vivado)
1. Open Vivado, then *Tools > Run Tcl Script* and choose `scripts/create_vivado_project.tcl`
   (or run `vivado -mode batch -source scripts/create_vivado_project.tcl` in this folder).
2. *Run Synthesis*, *Run Implementation*, *Generate Bitstream*.
3. Connect the Basys 3, *Open Hardware Manager > Program Device*.

(Manual way: create an RTL project for part `xc7a35tcpg236-1`, add `rtl/*.v`, add `constraints/basys3.xdc`, top = `digital_clock_top`.)

## Simulate
Top of the testbench: `sim/tb_digital_clock.v` (self-checking, prints PASS/FAIL).
- Vivado: set `tb_digital_clock` as the simulation top, *Run Simulation*, look at the Tcl console.
- Command line: `sh scripts/run_sim.sh`

## Files
| File | Job |
|---|---|
| `rtl/digital_clock_top.v` | Connects everything, mode multiplexer, alerts |
| `rtl/tick_generator.v` | 100 Hz / 1 Hz pulses and blink signals from 100 MHz |
| `rtl/button_pulse.v` | Debounce, one pulse per press |
| `rtl/clock_mode.v` | Time, calendar, leap year, editing |
| `rtl/alarm_mode.v` | Alarm, snooze, remaining time |
| `rtl/stopwatch_mode.v` | Stopwatch with 4 laps |
| `rtl/timer_mode.v` | Countdown timer, LED bar |
| `rtl/display_driver.v` | 4-digit multiplexed 7-segment driver with dimming |
| `rtl/two_digit.v`, `rtl/four_digit.v` | Binary to decimal digits |
| `constraints/basys3.xdc` | Pin constraints |
| `docs/` | LaTeX report (source + PDF) |
