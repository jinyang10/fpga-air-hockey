# KY-023 joystick + MAX 10 ADC setup

The **air_hockey** revision reads the KY-023 joystick through the MAX 10 ADC.
One Quartus IP block (`adc_qsys`) has to be generated once before it compiles;
the PLL is already provided.

## 1. Wiring (power OFF first)

The KY-023 module has 5 pins: **GND, +5V, VRx, VRy, SW**.

| KY-023 pin | DE10-Lite Arduino header | Notes |
|---|---|---|
| GND | GND | |
| +5V | **3.3V** | Yes, 3.3V even though the pin says +5V (see below) |
| VRx | **A0** (ADC1 channel 1) | analog header, not D0 |
| VRy | **A1** (ADC1 channel 2) | analog header, not D1 |
| SW  | **D0** (`ARDUINO_IO[0]`, FPGA pin AB5) | FPGA weak pull-up is turned on in the .qsf |

Use female-to-male jumper wires: the female end goes on the module's pins, the
male end into the DE10-Lite's Arduino header.

**Why 3.3V and not 5V:** many KY-023 boards have a pull-up resistor (spot
labelled **R1**, next to the SW pin) that pulls SW up to the module's supply. On
5V that puts 5V on D0, which is a 3.3V-only FPGA pin. On 3.3V it is safe
whether or not R1 is fitted. The joystick still works fully on 3.3V: the A0/A1
inputs accept 0-5V, so the readings just span about 0-2700 instead of
0-4095, the rest position reads about 1350 (hex ~546) instead of 2048
(hex 800), and the paddle speed thresholds (150 / 450 / 1000 counts from
centre) are all still reachable.

(If you are certain R1 is **not** fitted, 5V is also fine and gives the full
0-4095 range. Never connect 5V to any D-pin.)

## 2. Generate the ADC block (one time)

`adc_pll` is already written for you (`ip/adc_pll/adc_pll.v`). The ADC block
(`adc_qsys`) has to be produced by Quartus's own tools, because it wraps
Intel's ADC hardware.

### Option A (recommended): double-click the script

1. Close Quartus (or at least don't compile while this runs).
2. Double-click **`quartus/make_adc_ip.bat`**. It runs Quartus's Platform
   Designer from the command line using `quartus/make_adc_qsys.tcl`:
   Modular ADC core, **ADC control core only**, ADC input clock **10 MHz**,
   channels **1 and 2**.
3. Wait for **DONE** (about a minute). You now have
   `quartus/adc_qsys/synthesis/adc_qsys.qip`, which the `air_hockey` revision
   already points to.

If it says FAILED, send the ERROR lines, or use option B.

### Option B: the IP Catalog wizard

1. Open `quartus/air_hockey.qpf`, select revision **air_hockey** in the toolbar.
2. **Tools > IP Catalog**, search **Modular ADC**, double-click
   **Modular ADC core Intel FPGA IP**.
3. Save it in the **`quartus`** folder, named **adc_qsys**, Verilog.
4. Set: Core Configuration **ADC control core only**; ADC input clock
   **10 MHz**; Channels tab: **Use Channel 1** and **Use Channel 2** only.
5. **Generate HDL** (Verilog), **Finish**, and click **Yes** to add it to the project.
6. If compilation then complains that `adc_qsys/synthesis/adc_qsys.qip` is
   missing or duplicated, delete the `QIP_FILE adc_qsys/...` line from
   `quartus/air_hockey.qsf`. The wizard already added the IP in its own way.

Port names expected by `rtl/de10_lite_top.v` (both options produce these):

```
clock_clk, reset_sink_reset_n, adc_pll_clock_clk, adc_pll_locked_export,
command_valid, command_channel, command_startofpacket, command_endofpacket, command_ready,
response_valid, response_channel, response_data, response_startofpacket, response_endofpacket
```

## 3. Compile and bring up

1. Select revision **air_hockey**, Processing > Start Compilation.
   "Can't find module adc_qsys" or a missing `adc_qsys.qip` means step 2 didn't
   finish: run `make_adc_ip.bat` again and read its messages.
2. Program the board. Keep your hand off the joystick, press and release
   **KEY0** (the centre is measured a few milliseconds after release).
3. **SW9 = 1, SW8 = 0**: HEX3-HEX1 show the raw X reading. At rest about
   `546` on 3.3V (`800` on 5V); moving the stick left/right should swing it
   down toward `000` and up toward ~`A80` (`FFF` on 5V). **SW8 = 1** shows Y.
   If one never changes, check that wire (A0 vs A1) and that CH1/CH2 are enabled.
4. Press KEY1 (or click the stick) twice to start. If the paddle moves the
   wrong way, flip **SW7** (X) or **SW6** (Y). KY-023 modules are often
   mounted rotated, so one axis being reversed is normal.

## Without the IP (digital demo mode)

Select the **air_hockey_demo** revision in the toolbar drop-down and compile.
It needs no IP: SW2/SW3/SW4/SW5 act as left/right/up/down through the same
sampling FSM, so you can test VGA and gameplay right away. The final demo
should use the joystick revision.
