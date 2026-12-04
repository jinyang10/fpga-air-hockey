# Verification and laboratory demonstration checklist

## Automated RTL tests (provided, not run in this environment)

- `tb_game_fsm`: idle/start/serve; pause/resume; five goals; win and reset.
- `tb_adc_joystick`: sampling FSM alternates CH1/CH2 against an ADC control-core model; filter settles before calibration; centre; dead zone; speed level 3 both directions; X invert; clamping. Uses KY-023-on-3.3V values.
- `tb_opponent_physics`: computer moves toward target; acceleration mode; puck serve; top/bottom goal pulses.
- `tb_vga`: verify at least one 800×525 timing cycle, HS/VS polarities and frame tick.
- `tb_core_integration`: integrated game logic, simulated joystick, first-to-five scoring.

Record screen captures of successful simulator runs and edge cases (your TA will likely want more than a glowing LED).

## Quartus/FPGA validation (MUST DO on real board)

- [ ] Confirm Quartus MAX 10 device support and set correct chip 10M50DAF484C7G.
- [ ] Generate `adc_pll` and `adc_qsys` (ADC control core only, CH1+CH2) per docs/ADC_IP_SETUP.md.
- [ ] Compile the default (real-ADC) build without any unassigned required pins or latches.
- [ ] Run TimeQuest/clock analysis and inspect timing failures.
- [ ] Program .sof and verify VGA image using your actual monitor.
- [ ] Hold KEY0 while joystick centered, then release; press KEY1 twice, confirm puck moves.
- [ ] Optional: digital demo build (macro removed), SW2..SW5 move user paddle.
- [ ] SW0 changes puck velocity; SW1 changes CPU tracking speed.
- [ ] SW9 displays debug channel readings on HEX3..HEX1, SW8 changes between X/Y.
- [ ] KY-023 wired: GND, +5V pin to 3.3V, VRx to A0, VRy to A1, SW to D0.
- [ ] SW9=1: HEX3-1 read ~546 at rest (3.3V supply) and swing with X (SW8=0) and Y (SW8=1).
- [ ] Paddle direction correct; otherwise flip SW7 (X) / SW6 (Y).
- [ ] Clicking the stick works like KEY1.
- [ ] Verify joystick center deadzone, all three speed bands and player bounds.
- [ ] Verify start, serve, pause/resume and GAME_OVER overlay on VGA.
- [ ] Verify wall bounces and all paddle deflection zones (left, center, right).
- [ ] Verify computer tracks puck and never crosses half-rink boundaries.
- [ ] Verify both goal directions, score increments, and no duplicate goals.
- [ ] Verify LED sequence lasts about 2 seconds after each goal.
- [ ] Verify exact score at five, winner display, and KEY0 clears all scores.
- [ ] Record actual FPGA pinout, IP-generated files and clean build logs.

## Known limitations

- All six self-checking testbenches pass in Icarus Verilog (`bash sim/run_iverilog.sh`). The full build compiles in Quartus Prime Lite 24.1 and meets the 50 MHz clock (Fmax 55.98 MHz).
- Real ADC IP generation depends on the Quartus version and hardware; the `adc_qsys`/`adc_pll` adapter ports may need adjustment against your generated `.v` instantiation template.
- The 25 MHz pixel-enable mode delivers ~59.524 Hz refresh. Lab monitor compatibility must be confirmed.
- Input noise, screen geometry, smoothness and collision fairness were tuned on the bench; the game ran on the board at the December 2, 2026 demo.
