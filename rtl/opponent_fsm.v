// Computer paddle that tracks the puck from its own goal side.
module opponent_fsm (
    input wire clk, input wire reset_n, input wire frame_tick,
    input wire play_enable, input wire fast_cpu,
    input wire [9:0] puck_x, input wire [9:0] puck_y,
    output reg [9:0] cpu_x, output reg [9:0] cpu_y,
    output reg [1:0] tracking_state
);
    localparam HOLD=2'd0, LEFT=2'd1, RIGHT=2'd2;
    reg [9:0] desired_x, desired_y;
    wire [3:0] step = fast_cpu ? 4'd5 : 4'd3;
    // Target position
    wire puck_behind = (puck_y <= cpu_y + 10'd4);
    wire [9:0] x_gap = (cpu_x >= puck_x) ? cpu_x - puck_x : puck_x - cpu_x;
    wire [9:0] above_y = (puck_y < 10'd86)  ? 10'd56 :
                         (puck_y > 10'd245) ? 10'd215 : puck_y - 10'd30;
    reg [9:0] want_x;
    always @(*) begin
        if (puck_y < 10'd245) begin
            if (puck_behind) begin
                want_x    = (puck_x < 10'd320) ? puck_x + 10'd44 : puck_x - 10'd44;
                desired_y = (x_gap >= 10'd30) ? above_y : cpu_y;
            end else begin
                want_x    = puck_x;
                desired_y = above_y;
            end
            desired_x = (want_x < 10'd64) ? 10'd64 :
                        (want_x > 10'd576) ? 10'd576 : want_x;
        end else begin
            want_x = 10'd320; desired_x = 10'd320; desired_y = 10'd100;
        end
    end

    // Move toward the target once per frame
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            cpu_x <= 10'd320; cpu_y <= 10'd100; tracking_state <= HOLD;
        end else if (frame_tick && play_enable) begin
            if (cpu_x > desired_x + step) begin
                cpu_x <= cpu_x - step; tracking_state <= LEFT;
            end else if (cpu_x + step < desired_x) begin
                cpu_x <= cpu_x + step; tracking_state <= RIGHT;
            end else begin
                cpu_x <= desired_x; tracking_state <= HOLD;
            end
            if (cpu_y > desired_y + step) cpu_y <= cpu_y - step;
            else if (cpu_y + step < desired_y) cpu_y <= cpu_y + step;
            else cpu_y <= desired_y;
        end
    end
endmodule
