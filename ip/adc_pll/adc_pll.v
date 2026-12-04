// adc_pll.v -- 10 MHz -> 10 MHz PLL that clocks the MAX 10 ADC hard block.
// Written by hand as a direct instance of Intel's altpll megafunction (the
// same thing the ALTPLL IP Catalog wizard produces), so no wizard step is
// needed. Input: board ADC_CLK_10 (10 MHz). Output c0: 10 MHz, plus locked.
// FPGA-only: altpll comes from Quartus's built-in altera_mf library.
// (Simulation uses the stand-in in tb/adc_ip_models.v instead.)
`timescale 1 ps / 1 ps
module adc_pll (
    input  wire areset,
    input  wire inclk0,
    output wire c0,
    output wire locked
);
    wire [4:0] clk_out;
    assign c0 = clk_out[0];

    altpll altpll_component (
        .areset (areset),
        .inclk  ({1'b0, inclk0}),
        .clk    (clk_out),
        .locked (locked)
    );
    defparam
        altpll_component.bandwidth_type          = "AUTO",
        altpll_component.clk0_divide_by          = 1,
        altpll_component.clk0_duty_cycle         = 50,
        altpll_component.clk0_multiply_by        = 1,
        altpll_component.clk0_phase_shift        = "0",
        altpll_component.compensate_clock        = "CLK0",
        altpll_component.inclk0_input_frequency  = 100000,   // ps -> 10 MHz
        altpll_component.intended_device_family  = "MAX 10",
        altpll_component.lpm_hint                = "CBX_MODULE_PREFIX=adc_pll",
        altpll_component.lpm_type                = "altpll",
        altpll_component.operation_mode          = "NORMAL",
        altpll_component.pll_type                = "AUTO",
        altpll_component.port_areset             = "PORT_USED",
        altpll_component.port_inclk0             = "PORT_USED",
        altpll_component.port_locked             = "PORT_USED",
        altpll_component.port_clk0               = "PORT_USED",
        altpll_component.port_clk1               = "PORT_UNUSED",
        altpll_component.port_clk2               = "PORT_UNUSED",
        altpll_component.port_clk3               = "PORT_UNUSED",
        altpll_component.port_clk4               = "PORT_UNUSED",
        altpll_component.self_reset_on_loss_lock = "OFF",
        altpll_component.width_clock             = 5;
endmodule
