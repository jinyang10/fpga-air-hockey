# 50 MHz game/VGA master and 10 MHz vendor ADC reference.
create_clock -name clk50 -period 20.000 [get_ports {MAX10_CLK1_50}]
create_clock -name adc10 -period 100.000 [get_ports {ADC_CLK_10}]
# In the real-ADC build, add derive_pll_clocks and derive_clock_uncertainty.
derive_pll_clocks
derive_clock_uncertainty
