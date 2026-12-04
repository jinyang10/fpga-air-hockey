# Module interfaces and event timing

```
ADC_CH1/2 -> [Modular ADC control core] <-cmd/rsp-> adc_capture (sampling FSM + IIR) -> joystick_paddle -> player_x/y
                                       |                          |
KEY1 and joystick button -> button_debounce -> game_fsm <--- player_goal/cpu_goal
                                      |             ^
                                      |             |
                        state/play_enable/serve      |  goal_effect --> LEDR
                                      |             |
              +-----------------------+-------------+-------+
              |                       |                     |
        puck_physics <-------- cpu_x/y opponent_fsm <-- puck_x/y
              |                                         ^
              +------------> scoreboard -> HEX0/HEX5  |
              |                                       |
              +--------------+------------------------+
                             |
   vga_timing (pixel coords + frame_tick) -> vga_renderer -> RGB444, HS, VS
```

All handwritten logic uses `MAX10_CLK1_50` with clock enables. `frame_tick` is one 50 MHz cycle, asserted after each **800×525 at 25 MHz effective pixel rate** frame. Positions update on `frame_tick`. All goal signals are one 50 MHz cycle. The scoreboard reads a goal pulse and updates its score; the game FSM enters GOAL_SCORED on the same pulse. The LED effect timer reports one-cycle `goal_done` after a parameterized hold; GAME_OVER occurs after celebration when a score reaches 5.

## State semantics

- `IDLE_START`: first action enters SERVE_PUCK.
- `SERVE_PUCK`: second action emits one-clock `serve_pulse` and enters PLAY_ACTIVE.
- `PLAY_ACTIVE`: continuous frame physics and CPU tracking; action toggles `paused` without a sixth state. A goal enters GOAL_SCORED.
- `GOAL_SCORED`: frozen physics, goal effect for 2 seconds. Then SERVE_PUCK or GAME_OVER.
- `GAME_OVER`: final display and scores; reset by KEY0.

## Coordinate contract

- VGA active area: x 0..639, y 0..479.
- Rink interior: x 45..595, y 35..445, midline y≈240.
- Player center constrained to x 64..576 and y 265..425.
- CPU center constrained to x 64..576 and y 65..210.
- Goal mouth: x 260..380 (120 px) at y≈41 and y≈439.
- Paddle size approximately radius 18; puck radius approximately 6.
- `player_goal` means puck entered the **top** goal, so the human scores.
- `cpu_goal` means puck entered the **bottom** goal, so the computer scores.
- Speed switches can change velocity and tracking step sizes.

## Arcade compromises

- Fixed pixel/frame motion with 3-zone reflection (left/center/right), not a true subpixel simulation.
- The computer uses deterministic SEEK LEFT / HOLD / SEEK RIGHT movement and smoothly tracks Y within its half.
- Paddle movement follows calibrated ADC differences, with deadzone and 2/4/6 pixels-per-frame acceleration steps.
- The start state requires two button presses: one to enter serve, one to launch. Documented in README.
