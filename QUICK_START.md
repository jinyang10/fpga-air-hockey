# Quick start: compile, program and test on the DE10-Lite

Quartus Prime Lite (the project was made with 23.1std; newer/older Lite
versions will offer to convert it, click Yes).

## Part A: test the game now (no IP, about 10 minutes)

1. Unzip somewhere with **no spaces** in the path (for example `C:\fpga-air-hockey\`).
2. Quartus: **File > Open Project** > `quartus/air_hockey.qpf`.
3. In the toolbar revision drop-down (next to the project name), choose **air_hockey_demo**.
4. **Processing > Start Compilation** (Ctrl+L). Wait for the green check.
   If it stops with an error, copy the first red error line and send it.
5. Plug in the DE10-Lite over USB and the VGA monitor.
   **Tools > Programmer** > **Hardware Setup** > choose **USB-Blaster** > Close.
   If `air_hockey_demo.sof` isn't listed, click **Add File** and pick it.
   Tick **Program/Configure**, click **Start**.
6. Test:

| Do this | Expected |
|---|---|
| Look at the monitor | Rink, centre line, two paddles, puck, "AIR HOCKEY / PRESS START" |
| Press **KEY1** | "PRESS SERVE" |
| Press **KEY1** again | Puck starts moving |
| **SW2 / SW3** up then down | Your (blue, bottom) paddle moves left / right while on |
| **SW4 / SW5** | Paddle moves up / down (stays in your half) |
| Hit the puck with the paddle edges and middle | Angled vs straighter rebounds |
| Press **KEY1** during play | "PAUSED", everything freezes; again to resume |
| Let a goal in / score one | HEX0 (you) or HEX5 (computer) +1, LEDs flash ~2 s, then "PRESS SERVE" |
| **SW0** on | Faster puck. **SW1** on: faster computer paddle |
| First to 5 | "GAME OVER" + "YOU WIN" / "CPU WINS". **KEY0** resets to 0-0 |

Keep SW2-SW5 **off** when pressing KEY0 (they act as the joystick, and its
centre is measured right after reset).

## Part B: the real KY-023 joystick

1. Power off. Wire the joystick: **GND > GND, +5V pin > 3.3V, VRx > A0,
   VRy > A1, SW > D0** (details in `docs/ADC_IP_SETUP.md` section 1).
2. Double-click **`quartus/make_adc_ip.bat`** once and wait for **DONE**
   (it builds the ADC block; details/fallback in `docs/ADC_IP_SETUP.md` section 2).
3. In Quartus switch the revision drop-down to **air_hockey** (not air_hockey_demo!).
4. Compile, then program **`air_hockey.sof`** (not air_hockey_demo.sof) as in Part A.
5. Hands off the stick, press **KEY0**.
6. Test:

| Do this | Expected |
|---|---|
| **SW9** on, **SW8** off | HEX3-HEX1 show X, about `546` at rest, changing smoothly as you move left/right |
| **SW8** on | HEX3-HEX1 show Y, same behaviour for up/down |
| SW9 off, KEY1 twice, move the stick | Paddle follows; small tilt = slow, full tilt = fast, centre = still |
| Paddle goes the wrong way | Flip **SW7** (X) or **SW6** (Y) |
| Click the stick down | Same as KEY1 (start / serve / pause) |
| Then | Repeat the Part A gameplay checks with the joystick |

## If something goes wrong

- **Monitor says "no signal"**: check the VGA cable, re-program, try another monitor input.
- **Debug value stuck at `800`** (joystick revision): the ADC isn't returning data.
  Check the IP is "ADC control core only" with channels 1 and 2, and that it is in the project.
- **Value stuck at `000` or `FFF`**: wiring (VRx/VRy on A0/A1, not D0/D1), or no 3.3V.
- **Paddle drifts with hands off**: press KEY0 again without touching the stick.
- **Clicking the stick does nothing**: check SW goes to D0. KEY1 still works regardless.

Send any Quartus error message (the first red line) and it can be fixed quickly.
