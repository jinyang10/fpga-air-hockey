# FPGA Air Hockey

A real-time, single-player air hockey game written in Verilog for the Terasic DE10-Lite board (Intel MAX 10, 10M50DAF484C7G). You move your paddle with an analog thumb joystick, read through the MAX 10’s on-chip 12-bit ADC. A rule-based tracking controller drives the computer’s paddle. The game is drawn on a 640 × 480 VGA monitor, and the first to 5 goals wins.

This was a four-person course project for EECS 3216 (Digital Systems Engineering) at York University, Fall 2026. The game ran on the board with the real joystick at the final demo on December 2, 2026.

## Results

| | |
|---|---|
| Logic elements | 2,471 / 49,760 (5%) |
| Registers | 398 |
| Memory bits | 0 (no frame buffer: pixel colours are computed on the fly) |
| PLLs / ADC blocks | 1 / 1 |
| Timing | Meets the 50 MHz clock (Fmax 55.98 MHz) |
| Verification | 6 self-checking testbenches, all passing |

The Quartus reports are in `quartus/` (`air_hockey.fit.summary`, `air_hockey.sta.rpt`).

## How it works

- **One clock domain.** All of the logic runs on the 50 MHz board clock with clock enables: a 25 MHz pixel enable, and a `frame_tick` once per frame (about 59.5 Hz). Game state updates once per frame.
- **Joystick:** `adc_capture` is a 4-state FSM that alternates X and Y conversions on Intel’s Modular ADC core and low-pass filters each axis. `joystick_paddle` calibrates the resting centre at reset, applies a ±150-count dead zone, and moves the paddle at 2, 4 or 6 px/frame.
- **Video:** `vga_timing` generates 640 × 480 sync from 800 × 525 counters. `vga_renderer` is purely combinational and picks each pixel’s colour from the object positions and a 5 × 7 font (`vga_text`).
- **Physics:** `puck_physics` keeps the puck’s position and signed velocity in registers. Each frame it checks the next position against both paddles (`paddle_hit`: a bounding-box test on all four faces, with angled rebounds), then walls and goal mouths.
- **Game flow:** `game_fsm` (IDLE_START → SERVE_PUCK → PLAY_ACTIVE ⇄ pause → GOAL_SCORED → GAME_OVER), `scoreboard`, `goal_effect` (2-second LED pattern), `opponent_fsm`, and `button_debounce`.

More detail is in `docs/ARCHITECTURE.md`.

## Team and contributions

Each subsystem had one owner. Modules were wired together in `air_hockey_core.v` and `de10_lite_top.v`.

| Subsystem | Modules |
|---|---|
| Joystick ADC interface | `adc_capture`, `joystick_paddle`, `button_debounce`, ADC and PLL IP setup |
| VGA timing, renderer and displays | `vga_timing`, `vga_renderer`, `vga_text`, `hex7seg` |
| Puck physics, collision and scoring | `puck_physics` (with `paddle_hit`), `scoreboard`, `goal_effect` |
| Opponent and game FSMs, integration | `opponent_fsm`, `game_fsm`, `air_hockey_core`, `de10_lite_top` |

**AI assistance:** we used Claude (Anthropic) during development to draft, debug and simplify parts of the HDL and testbenches. Each owner reviewed, tested and revised their modules, and the group integrated and tested everything on the board. In the physics module, the original circular collision check missed the 50 MHz timing constraint by 5.6 ns, so it was replaced with the bounding-box test that is used now.

## Build and run

The Quartus Prime Lite 24.1 project is `quartus/air_hockey.qpf`. It has two revisions:

- **air_hockey**: the full build with the real joystick. Generate the ADC core once with `quartus/make_adc_ip.bat` (steps are in `docs/ADC_IP_SETUP.md`).
- **air_hockey_demo**: builds without the ADC. Switches SW2–SW5 stand in for the joystick, so you can test the game before wiring anything.

Step-by-step instructions are in `QUICK_START.md`. Wiring: joystick X to A0, Y to A1, and the button to Arduino IO0.

## Simulation

```bash
bash sim/run_iverilog.sh
```

In Questa or ModelSim, run `do sim/run_modelsim.do` from the project root. Long counters are shortened through parameters, and `tb/adc_ip_models.v` stands in for the Intel IP in simulation.

| Testbench | Checks |
|---|---|
| `tb_adc_joystick` | Sampling FSM, filter settling, calibration, dead zone, speeds, axis invert, limits |
| `tb_vga` | 800 × 525 frame, sync pulses, one `frame_tick` per frame |
| `tb_paddle_contact` | Hits from the front, side, behind and corners; push-out; own goals |
| `tb_opponent_physics` | Opponent tracking, serve, goals at both ends |
| `tb_game_fsm` | Five goals, pause, win and reset |
| `tb_core_integration` | A virtual joystick plays a full game to 5 goals |

## Controls

| Input | Action |
|---|---|
| KEY0 | Reset the game and recalibrate the joystick (keep the stick centred) |
| KEY1 or joystick button | Start, serve, and pause or resume |
| SW0 / SW1 | Fast puck / fast computer paddle |
| SW6 / SW7 | Invert the Y / X joystick axis |
| SW9 (SW8 picks X or Y) | Show the raw 12-bit ADC reading on HEX3–HEX1 |
| HEX0 / HEX5 | Player / computer score |
| LEDR | Goal light pattern |

## Third-party parts

- Intel Modular ADC core (Platform Designer) and ALTPLL: Intel IP, generated in Quartus.
- DE10-Lite pin locations: from the Terasic DE10-Lite User Manual.
