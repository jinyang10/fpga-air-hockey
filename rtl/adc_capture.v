// Joystick ADC sampler: alternates X and Y conversions through the ADC
// control core and low-pass filters each axis.
module adc_capture #(
    parameter [4:0]   CH_X         = 5'd1,
    parameter [4:0]   CH_Y         = 5'd2,
    parameter integer SETTLE_PAIRS = 256
) (
    input  wire        clk,
    input  wire        reset_n,
    // ADC command interface
    output reg         cmd_valid,
    output reg  [4:0]  cmd_channel,
    output wire        cmd_sop,
    output wire        cmd_eop,
    input  wire        cmd_ready,
    // ADC response interface
    input  wire        response_valid,
    input  wire [4:0]  response_channel,
    input  wire [11:0] response_data,
    // Filtered and raw samples
    output wire [11:0] sample_x,
    output wire [11:0] sample_y,
    output reg         valid_x,
    output reg         valid_y,
    output reg  [11:0] raw_x,
    output reg  [11:0] raw_y
);
    assign cmd_sop = 1'b1;
    assign cmd_eop = 1'b1;

    localparam [1:0] REQ_X = 2'd0, WAIT_X = 2'd1, REQ_Y = 2'd2, WAIT_Y = 2'd3;
    reg [1:0] state;

    // Running-average filter: acc holds 8x the filtered value, and each new
    // sample replaces one eighth of it
    reg [14:0] acc_x, acc_y;
    assign sample_x = acc_x[14:3];
    assign sample_y = acc_y[14:3];

    reg        first_x, first_y;
    reg [15:0] pair_count;
    wire       settled = (pair_count >= SETTLE_PAIRS);

    // Sampling state machine
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            state       <= REQ_X;
            cmd_valid   <= 1'b0;
            cmd_channel <= CH_X;
            acc_x       <= {12'd2048, 3'b000};
            acc_y       <= {12'd2048, 3'b000};
            raw_x       <= 12'd2048;
            raw_y       <= 12'd2048;
            first_x     <= 1'b1;
            first_y     <= 1'b1;
            pair_count  <= 16'd0;
            valid_x     <= 1'b0;
            valid_y     <= 1'b0;
        end else begin
            valid_x <= 1'b0;
            valid_y <= 1'b0;
            case (state)
                REQ_X: begin
                    cmd_valid   <= 1'b1;
                    cmd_channel <= CH_X;
                    if (cmd_valid && cmd_ready) begin
                        cmd_valid <= 1'b0;
                        state     <= WAIT_X;
                    end
                end
                WAIT_X: begin
                    if (response_valid && response_channel == CH_X) begin
                        raw_x   <= response_data;
                        if (first_x) acc_x <= {response_data, 3'b000};
                        else acc_x <= acc_x - (acc_x >> 3) + response_data;
                        first_x <= 1'b0;
                        valid_x <= settled;
                        state   <= REQ_Y;
                    end
                end
                REQ_Y: begin
                    cmd_valid   <= 1'b1;
                    cmd_channel <= CH_Y;
                    if (cmd_valid && cmd_ready) begin
                        cmd_valid <= 1'b0;
                        state     <= WAIT_Y;
                    end
                end
                WAIT_Y: begin
                    if (response_valid && response_channel == CH_Y) begin
                        raw_y   <= response_data;
                        if (first_y) acc_y <= {response_data, 3'b000};
                        else acc_y <= acc_y - (acc_y >> 3) + response_data;
                        first_y <= 1'b0;
                        valid_y <= settled;
                        if (!settled) pair_count <= pair_count + 16'd1;
                        state   <= REQ_X;
                    end
                end
            endcase
        end
    end
endmodule
