# From inside the project root: do sim/run_modelsim.do
if {![file exists work]} {vlib work}
vmap work work
eval vlog -sv -work work [glob rtl/*.v] [glob tb/*.v]
foreach tb {tb_game_fsm tb_adc_joystick tb_opponent_physics tb_paddle_contact tb_vga tb_core_integration} {
    puts "===== $tb ====="
    vsim -t 1ns work.$tb
    run -all
    quit -sim
}
puts "===== Elaborating top level in real-ADC mode (IP stand-in models) ====="
vlog -sv -work work +define+USE_REAL_ADC rtl/de10_lite_top.v
vsim -t 1ns work.de10_lite_top
run 2us
quit -sim
puts "===== End of tests (check PASS/FAIL above) ====="
