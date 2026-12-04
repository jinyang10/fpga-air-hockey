# make_adc_qsys.tcl -- builds the MAX 10 ADC block "adc_qsys" for this project.
# Run by make_adc_ip.bat (qsys-script). Equivalent to the IP Catalog wizard with:
#   Modular ADC core, Core Variant = ADC control core only,
#   ADC input clock = 10 MHz, channels 1 (Arduino A0) and 2 (Arduino A1).
package require qsys

create_system adc_qsys
set_project_property DEVICE_FAMILY {MAX 10}
set_project_property DEVICE {10M50DAF484C7G}

# 50 MHz system clock (MAX10_CLK1_50) and active-low reset come in through a
# clock source, so the ADC component knows its clock frequency.
add_instance clk_0 clock_source
set_instance_parameter_value clk_0 clockFrequency      {50000000.0}
set_instance_parameter_value clk_0 clockFrequencyKnown {true}
set_instance_parameter_value clk_0 resetSynchronousEdges {NONE}

add_instance modular_adc_0 altera_modular_adc
set_instance_parameter_value modular_adc_0 CORE_VAR   {3}          ;# 3 = ADC control core only
set_instance_parameter_value modular_adc_0 clkdiv     {1}          ;# ADC input clock: 1 = 10 MHz (from adc_pll)
set_instance_parameter_value modular_adc_0 use_ch1    {true}       ;# Arduino A0 = joystick VRx
set_instance_parameter_value modular_adc_0 use_ch2    {true}       ;# Arduino A1 = joystick VRy

# Export every interface so the top-level ports are named exactly as
# rtl/de10_lite_top.v expects: clock_clk, reset_sink_reset_n,
# adc_pll_clock_clk, adc_pll_locked_export, command_*, response_*.
add_connection clk_0.clk modular_adc_0.clock
add_connection clk_0.clk_reset modular_adc_0.reset_sink

add_interface clock clock sink
set_interface_property clock EXPORT_OF clk_0.clk_in
add_interface reset_sink reset sink
set_interface_property reset_sink EXPORT_OF clk_0.clk_in_reset
add_interface adc_pll_clock clock sink
set_interface_property adc_pll_clock EXPORT_OF modular_adc_0.adc_pll_clock
add_interface adc_pll_locked conduit end
set_interface_property adc_pll_locked EXPORT_OF modular_adc_0.adc_pll_locked
add_interface command avalon_streaming sink
set_interface_property command EXPORT_OF modular_adc_0.command
add_interface response avalon_streaming source
set_interface_property response EXPORT_OF modular_adc_0.response

save_system adc_qsys.qsys
