# ChronoFour – Digital Clock on Basys 3

A four-mode digital clock written in Verilog HDL for the **Digilent Basys 3** (Artix-7, 100 MHz) board.
One design gives a **clock with calendar, an alarm clock, a stopwatch and a countdown timer**, and all four keep running together. Changing the display mode never stops the others.

Term project for **EC2L103 – Digital Electronic Circuits**, Department of Electronics and Communication Engineering, IIT Bhubaneswar.

| | |
|---|---|
| **Team** | Chemitiganti Siva Sai (25EC01002), Abhay Chaudhary (25EC01001) |
| **Instructor** | Srinivas Boppu |
| **Board** | Digilent Basys 3 (xc7a35tcpg236-1) |
| **Language / Tool** | Verilog HDL / Xilinx Vivado |

---

## Features

- **Clock + calendar**: hours, minutes, seconds, day, month and year (0001–9999) with leap-year handling
- **12 / 24-hour display**: the right-most dot shows PM in 12-hour mode
- **Alarm** with a 5-minute **snooze**, an armed indicator and a *time remaining* view
- **Stopwatch** with centiseconds and **4 stored laps**
- **Countdown timer** with preset restore and an LED countdown bar for the last 16 seconds
- **Edit with +1 / −1 buttons**: no binary entry on the switches, and the edited digits blink
- **Hourly chime** (LEDs flash and the buzzer sounds)
- **4-level display brightness** using PWM
- Optional **buzzer** on Pmod JA1

---

## Controls

### Slide switches

| Switch | Function |
|---|---|
| `SW[15:14]` | Mode: `00` clock, `01` alarm, `10` stopwatch, `11` timer |
| `SW[13:12]` | View: what the four digits show (depends on the mode) |
| `SW[11]` | 12-hour format on / off |
| `SW[10:9]` | Brightness (`00` brightest, `11` dimmest) |
| `SW[5]` | Hourly chime on / off |
| `SW[4]` | Alarm armed |
| `SW[3:1]` | Field to edit (clock, alarm, timer) or lap number (stopwatch) |
| `SW[0]` | SET: while `1`, `BTNU` / `BTND` edit the selected field |

### Buttons

| Mode | BTNU / BTND | BTNC | BTNL / BTNR | Views (`SW[13:12]`) |
|---|---|---|---|---|
| Clock | +1 / −1 on the selected field (hour, minute, day, month, year, seconds → 0) | – | – | `HH:MM`, `MM:SS`, `DD:MM`, `YYYY` |
| Alarm | +1 / −1 on alarm hour or minute | Stop (while ringing) | Snooze (while ringing) / – | alarm time, current time, time remaining |
| Stopwatch | – | Start / stop | Lap / reset | `SS.CC`, `MM:SS`, lap `SS.CC`, lap `MM:SS` |
| Timer | +1 / −1 on hour, minute, second | Start / pause, stop alert | Restore preset / clear | `MM:SS` or `HH:MM` |

While the alarm is ringing, `BTNC` and `BTNL` always belong to the alarm, in any mode.

### Field select (`SW[3:1]`) in clock mode

`000` hour · `001` minute · `010` day · `011` month · `100` year · `101` seconds → 0

---

## How it works

```
16 switches ─┐
5 buttons ───┼─► button_pulse ×5 ─┐
100 MHz clk ─┴─► tick_generator ───┤
                                   ├─► clock_mode ──┐
                                   ├─► alarm_mode ──┤
                                   ├─► stopwatch ───┼─► display mux ─► display_driver ─► 7-segment
                                   └─► timer_mode ──┘
                                        └─► alert logic ─► 16 LEDs + buzzer
```

Every mode produces the same kind of output, **four decimal digits and four decimal points**, so one display driver serves all of them. The top module only chooses which mode is shown and which one receives the button presses.

---

## Repository structure

```
Digital-Clock/
├── README.md
└── Digital_Clock/
    ├── digital_clock_top.v   # top module: connects everything, display mux, LEDs, buzzer
    ├── tick_generator.v      # 10 ms tick, 1 s tick, blink signals from the 100 MHz clock
    ├── button_pulse.v        # synchroniser + debounce, one clock-wide pulse per press
    ├── clock_mode.v          # time and calendar counters, leap year, editing, 12/24 h
    ├── alarm_mode.v          # alarm time, ring, snooze, remaining time
    ├── stopwatch_mode.v      # centisecond counter, 4 lap registers
    ├── timer_mode.v          # countdown, preset restore, done flag, LED bar
    ├── display_driver.v      # digit scanning, 7-segment decoder, PWM brightness
    ├── two_digit.v           # binary → two decimal digits
    ├── four_digit.v          # binary → four decimal digits
    └── basys3.xdc            # pin constraints for the Basys 3
```

### Module summary

| Module | Purpose |
|---|---|
| `digital_clock_top` | Top module. Connects all blocks, routes buttons to the active mode, selects the display source, drives LEDs and buzzer |
| `tick_generator` | Counts clock cycles to make a 10 ms pulse, a 1 s pulse and blinking levels (1 Hz, 5 Hz) |
| `button_pulse` | Passes a button through two flip-flops, accepts it after 10 ms of stable level, and outputs one pulse per press |
| `clock_mode` | Chained counters from seconds up to year, leap-year rule, field editing, four views |
| `alarm_mode` | Keeps the user's alarm time and the actual ring time; snooze moves the ring time to now + 5 minutes |
| `stopwatch_mode` | Counts 100 ticks per second up to 99 minutes; laps are stored as `{min, sec, cs}` |
| `timer_mode` | Counts down once per second with borrow; cannot start from zero; remembers the last preset |
| `display_driver` | Lights one digit at a time at about 380 frames per second; PWM on the anodes for brightness |
| `two_digit`, `four_digit` | Split a binary number into decimal digits using `/` and `%` |

---

## Build and run in Vivado

1. Create a new RTL project for the part **xc7a35tcpg236-1**.
2. Add all `.v` files from `Digital_Clock/` as design sources.
3. Add `Digital_Clock/basys3.xdc` as the constraints file.
4. Set **`digital_clock_top`** as the top module.
5. Run **Synthesis → Implementation → Generate Bitstream**.
6. Open **Hardware Manager**, connect the Basys 3 and program the device.

The clock starts at **01/01/2026 00:00:00** after power-up or reprogramming.

### Quick start on the board

1. Set `SW[15:14] = 00` (clock), `SW[0] = 1`, `SW[3:1] = 000` (hour).
2. Press `BTNU` / `BTND` to set the hour, change `SW[3:1]` for the minute, day, month and year.
3. Set `SW[0] = 0` to finish editing. Use `SW[13:12]` to look at the different views.
4. For the alarm, set `SW[15:14] = 01`, edit the time with `SW[0] = 1`, then turn on `SW[4]` to arm it.

### Optional buzzer

Connect a buzzer to **Pmod JA1**. It beeps at about 760 Hz in the 5 Hz flash rhythm. The design works without it.

---

## Verilog concepts used

- Continuous `assign` for ring detection, the display multiplexer, LED and buzzer logic
- Conditional operator `?:` for counter wrap-around, 12/24-hour conversion and the 4-way display mux
- Concatenation `{ }` for lap words and the 16-bit BCD bus
- Arithmetic, relational and equality operators for counters, leap year and alarm match
- Shift `(17'd1 << second) - 1` for the timer's LED countdown bar
- One clocked `always` block per register group
