// Player paddle control from the joystick, with centre calibration at reset.
module joystick_paddle (
    input wire clk, input wire reset_n, input wire frame_tick,
    input wire [11:0] adc_x, input wire [11:0] adc_y,
    input wire valid_x, input wire valid_y,
    input wire invert_x, input wire invert_y,
    output reg [9:0] paddle_x, output reg [9:0] paddle_y,
    output wire calibrated
);
    reg [11:0] center_x, center_y;
    reg x_ready, y_ready;
    assign calibrated = x_ready && y_ready;

    // Joystick deflection from the centre
    wire signed [12:0] now_x = {1'b0, adc_x};
    wire signed [12:0] now_y = {1'b0, adc_y};
    wire signed [12:0] mid_x = {1'b0, center_x};
    wire signed [12:0] mid_y = {1'b0, center_y};
    wire signed [12:0] raw_dx = now_x - mid_x;
    wire signed [12:0] raw_dy = now_y - mid_y;
    wire signed [12:0] delta_x = invert_x ? -raw_dx : raw_dx;
    wire signed [12:0] delta_y = invert_y ? -raw_dy : raw_dy;

    // Speed level (3 levels plus dead zone) from threshold comparators
    reg [3:0] step_x, step_y;
    always @(*) begin
        if (delta_x > 1000 || delta_x < -1000) step_x = 6;
        else if (delta_x > 450 || delta_x < -450) step_x = 4;
        else if (delta_x > 150 || delta_x < -150) step_x = 2;
        else step_x = 0;
        if (delta_y > 1000 || delta_y < -1000) step_y = 6;
        else if (delta_y > 450 || delta_y < -450) step_y = 4;
        else if (delta_y > 150 || delta_y < -150) step_y = 2;
        else step_y = 0;
    end

    // Calibration and per-frame paddle movement
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            center_x<=12'd2048; center_y<=12'd2048;
            x_ready<=0; y_ready<=0;
            paddle_x<=10'd320; paddle_y<=10'd390;
        end else begin
            if (valid_x && !x_ready) begin center_x<=adc_x; x_ready<=1; end
            if (valid_y && !y_ready) begin center_y<=adc_y; y_ready<=1; end
            if (frame_tick && calibrated) begin
                if (delta_x < -150) begin
                    if (paddle_x > 10'd64 + step_x)
                        paddle_x <= paddle_x - step_x;
                    else paddle_x <= 10'd64;
                end else if (delta_x > 150) begin
                    if (paddle_x + step_x < 10'd576)
                        paddle_x <= paddle_x + step_x;
                    else paddle_x <= 10'd576;
                end
                if (delta_y < -150) begin
                    if (paddle_y > 10'd265 + step_y)
                        paddle_y <= paddle_y - step_y;
                    else paddle_y <= 10'd265;
                end else if (delta_y > 150) begin
                    if (paddle_y + step_y < 10'd425)
                        paddle_y <= paddle_y + step_y;
                    else paddle_y <= 10'd425;
                end
            end
        end
    end
endmodule
