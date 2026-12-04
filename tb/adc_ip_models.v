// Simulation-only models of the ADC IP blocks (not part of the Quartus build).
`timescale 1ns/1ps
// ADC clock PLL model
module adc_pll (input wire inclk0, input wire areset, output wire c0, output reg locked);
    assign c0 = inclk0;
    initial locked = 1'b0;
    always @(posedge inclk0 or posedge areset)
        if (areset) locked <= 1'b0; else locked <= 1'b1;
endmodule

// ADC control core model
module adc_qsys #(parameter integer CONV_CYCLES = 20) (
    input  wire        clock_clk,
    input  wire        reset_sink_reset_n,
    input  wire        adc_pll_clock_clk,
    input  wire        adc_pll_locked_export,
    input  wire        command_valid,
    input  wire [4:0]  command_channel,
    input  wire        command_startofpacket,
    input  wire        command_endofpacket,
    output wire        command_ready,
    output reg         response_valid,
    output reg  [4:0]  response_channel,
    output reg  [11:0] response_data,
    output reg         response_startofpacket,
    output reg         response_endofpacket
);
    reg [11:0] ch_value [0:8];
    integer i;
    initial for (i = 0; i <= 8; i = i + 1) ch_value[i] = 12'd2048;
    reg busy; reg [4:0] ch; integer cnt;
    assign command_ready = !busy && adc_pll_locked_export;
    always @(posedge clock_clk or negedge reset_sink_reset_n) begin
        if (!reset_sink_reset_n) begin
            busy <= 1'b0; cnt <= 0; ch <= 5'd0;
            response_valid <= 1'b0; response_channel <= 5'd0; response_data <= 12'd0;
            response_startofpacket <= 1'b0; response_endofpacket <= 1'b0;
        end else begin
            response_valid <= 1'b0;
            if (!busy) begin
                if (command_valid && command_ready) begin
                    busy <= 1'b1; ch <= command_channel; cnt <= 0;
                end
            end else if (cnt == CONV_CYCLES - 1) begin
                busy <= 1'b0;
                response_valid <= 1'b1; response_channel <= ch;
                response_data <= ch_value[ch];
                response_startofpacket <= 1'b1; response_endofpacket <= 1'b1;
            end else cnt <= cnt + 1;
        end
    end
endmodule
