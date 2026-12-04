#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p sim/output
for tb in tb_game_fsm tb_adc_joystick tb_opponent_physics tb_paddle_contact tb_vga tb_core_integration; do
    echo "===== $tb ====="
    iverilog -g2012 -Wall -s "$tb" -o "sim/output/$tb.vvp" rtl/*.v tb/adc_ip_models.v "tb/$tb.v"
    vvp "sim/output/$tb.vvp"
done
echo "===== Compiling FPGA top (digital-demo mode) ====="
iverilog -g2012 -Wall -s de10_lite_top -o sim/output/top.vvp rtl/*.v
echo "===== Compiling FPGA top (real-ADC mode, with IP stand-in models) ====="
iverilog -g2012 -Wall -DUSE_REAL_ADC -s de10_lite_top -o sim/output/top_adc.vvp rtl/*.v tb/adc_ip_models.v
echo "All simulations and baseline compilation passed."
