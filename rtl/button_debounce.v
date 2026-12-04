// Button synchronizer and debouncer that outputs a pulse on each press.
module button_debounce #(
    parameter integer STABLE_CYCLES = 250000
) (
    input wire clk, input wire reset_n, input wire button_n,
    output reg press_pulse
);
    reg [1:0] synchronizer;
    reg stable_n;
    reg [31:0] counter;
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            synchronizer <= 2'b11;
            stable_n <= 1'b1;
            counter <= 0;
            press_pulse <= 0;
        end else begin
            synchronizer <= {synchronizer[0], button_n};
            press_pulse <= 0;
            if (synchronizer[1] == stable_n) counter <= 0;
            else if (counter >= STABLE_CYCLES-1) begin
                counter <= 0;
                stable_n <= synchronizer[1];
                if (stable_n && !synchronizer[1]) press_pulse <= 1;
            end else counter <= counter + 1'b1;
        end
    end
endmodule
