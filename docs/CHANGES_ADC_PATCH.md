# ADC / KY-023 patch (Nov 30)

Why: in the previous version the real-ADC build used the Modular ADC
"standard sequencer", whose Run bit (default 0) must be written over Avalon-MM
before it converts anything. That interface was never connected, so the
joystick readings would have stayed frozen. The proposal also promises an
"ADC Sampling FSM alternately reading X and Y" with signal conditioning,
which the old pass-through capture register did not provide.

| File | Change |
|---|---|
| `rtl/adc_capture.v` | Rewritten as the ADC Sampling FSM (REQ_X, WAIT_X, REQ_Y, WAIT_Y) driving the ADC control core's command/response interfaces, plus a per-axis IIR low-pass filter and a settle period before the first valid sample. Raw samples are also output for the HEX debug display. |
| `rtl/de10_lite_top.v` | `adc_qsys` instance now uses command + response ports (ADC control core only). Digital demo mode is now a stand-in responder, so the same FSM runs in both modes. HEX debug shows raw values. |
| `rtl/joystick_paddle.v` | Added `invert_x` (SW7). Calibrates on the first settled filtered sample. |
| `rtl/air_hockey_core.v` | Connects SW7 to `invert_x`. |
| `quartus/air_hockey.qpf/.qsf`, `air_hockey_demo.qsf` | Two revisions: `air_hockey_demo` (no IP, switches) and `air_hockey` (KY-023 via ADC, `USE_REAL_ADC`). |
| `ip/adc_pll/adc_pll.v` | New: hand-written altpll instance (10 MHz to 10 MHz + locked), replaces the ALTPLL wizard step. |
| `QUICK_START.md` | New: compile / program / test steps. |
| `tb/adc_ip_models.v` | New: simulation-only models of `adc_qsys` / `adc_pll`. |
| `tb/tb_adc_joystick.v` | Rewritten for the new FSM, using KY-023-on-3.3V values. |
| `sim/run_iverilog.sh`, `sim/run_modelsim.do` | Include the models; also elaborate the real-ADC top level. |
| `docs/ADC_IP_SETUP.md` | KY-023 wiring (3.3V supply, SW on D0) and "ADC control core only" IP settings. |
| `README.md`, `docs/TEST_PLAN.md`, `docs/ARCHITECTURE.md` | Updated to match. |

Unchanged: VGA, renderer/text, game FSM, scoreboard, goal LEDs, puck physics,
opponent FSM, debounce, pin assignments.

## Update (Nov 30, afternoon)

| File | Change |
|---|---|
| `quartus/make_adc_qsys.tcl`, `quartus/make_adc_ip.bat` | New: one double-click generates the ADC block (`adc_qsys`: Modular ADC core, ADC control core only, 10 MHz ADC clock, channels 1-2) with Quartus's command-line Platform Designer tools. |
| `quartus/air_hockey.qsf` | Joystick revision now includes `adc_qsys/synthesis/adc_qsys.qip`. |
