// move the puck, handle bounces, and signal goals
module puck_physics (
    input wire clk, input wire reset_n, input wire frame_tick,
    input wire play_enable, input wire serve_pulse, input wire fast_puck,
    // paddle and puck coordinates are measured at their centres
    input wire [9:0] player_x, input wire [9:0] player_y,
    input wire [9:0] cpu_x, input wire [9:0] cpu_y,
    output reg [9:0] puck_x, output reg [9:0] puck_y,
    // velocity is in pixels per frame. positive x is right and positive y is down
    output reg signed [5:0] vx, output reg signed [5:0] vy,
    output reg player_goal, output reg cpu_goal
);
    // limits for the puck's centre and the opening in each end wall
    // the wall limits leave room for the 6 pixels from the puck's centre to its edge
    localparam signed [11:0] LEFT_X = 51,  RIGHT_X  = 589;
    localparam signed [11:0] TOP_Y  = 41,  BOTTOM_Y = 439;
    localparam signed [11:0] GOAL_L = 260, GOAL_R   = 380;
    reg serve_direction;
    // sw0 changes how fast the puck moves away from a paddle
    wire [2:0] speed = fast_puck ? 3'd4 : 3'd3;

    // add leading zeroes to keep the same coordinate values in signed math
    wire signed [11:0] cur_x = {2'b00, puck_x};
    wire signed [11:0] cur_y = {2'b00, puck_y};
    // try moving one frame ahead, then use that position to check for hits
    wire signed [11:0] move_x = cur_x + vx;
    wire signed [11:0] move_y = cur_y + vy;

    // use the same hit check for the player and cpu paddles
    // p_ holds the player's result, and c_ holds the cpu's result
    wire p_hit, c_hit;
    wire signed [11:0] p_x, p_y, c_x, c_y;
    wire signed [5:0] p_vx, p_vy, c_vx, c_vy;
    // if the hit is right at the centre, default_up sends the puck up for the player
    // and down for the cpu
    paddle_hit u_player_hit (
        .px(move_x), .py(move_y), .cx(player_x), .cy(player_y),
        .vx(vx), .vy(vy), .speed(speed), .default_up(1'b1),
        .hit(p_hit), .out_x(p_x), .out_y(p_y), .out_vx(p_vx), .out_vy(p_vy)
    );
    paddle_hit u_cpu_hit (
        .px(move_x), .py(move_y), .cx(cpu_x), .cy(cpu_y),
        .vx(vx), .vy(vy), .speed(speed), .default_up(1'b0),
        .hit(c_hit), .out_x(c_x), .out_y(c_y), .out_vx(c_vx), .out_vy(c_vy)
    );

    // use the bounce if a paddle was hit, or keep the planned move
    // if both paddles report a hit, the player bounce takes priority
    reg signed [11:0] new_x, new_y;
    reg signed [5:0] new_vx, new_vy;
    always @(*) begin
        if (p_hit) begin
            new_x = p_x; new_y = p_y; new_vx = p_vx; new_vy = p_vy;
        end else if (c_hit) begin
            new_x = c_x; new_y = c_y; new_vx = c_vx; new_vy = c_vy;
        end else begin
            new_x = move_x; new_y = move_y; new_vx = vx; new_vy = vy;
        end
    end
    // check the horizontal position after any paddle bounce, including both goal edges
    wire in_mouth = (new_x >= GOAL_L) && (new_x <= GOAL_R);

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            // start with the puck at rest in the middle
            puck_x <= 10'd320; puck_y <= 10'd240;
            vx <= 0; vy <= 0;
            player_goal <= 0; cpu_goal <= 0;
            serve_direction <= 0;
        end else begin
            // a goal sets its signal for one clock cycle, then the next clock clears it
            player_goal <= 0; cpu_goal <= 0;
            if (serve_pulse) begin
                // start from the middle and use the direction saved after the last goal
                puck_x <= 10'd320; puck_y <= 10'd240;
                // the first serve goes up and right. the other serve goes down and left
                vx <= serve_direction ? -6'sd2 : 6'sd2;
                vy <= serve_direction ? 6'sd3 : -6'sd3;
            end else if (frame_tick && play_enable) begin
                // normal movement only updates on a frame tick while play is enabled
                // reaching an end wall inside its opening scores a goal instead of a bounce
                if (new_y <= TOP_Y && in_mouth) begin
                    // the top goal gives the player a point and flips the next serve
                    player_goal <= 1;
                    puck_x <= 10'd320; puck_y <= 10'd240;
                    vx <= 0; vy <= 0; serve_direction <= ~serve_direction;
                end else if (new_y >= BOTTOM_Y && in_mouth) begin
                    // the bottom goal gives the cpu a point and flips the next serve
                    cpu_goal <= 1;
                    puck_x <= 10'd320; puck_y <= 10'd240;
                    vx <= 0; vy <= 0; serve_direction <= ~serve_direction;
                end else begin
                    // side walls clamp x and reverse vx if the puck is moving outward
                    if (new_x <= LEFT_X) begin
                        puck_x <= 10'd51;
                        vx <= (new_vx < 0) ? -new_vx : new_vx;
                    end else if (new_x >= RIGHT_X) begin
                        puck_x <= 10'd589;
                        vx <= (new_vx > 0) ? -new_vx : new_vx;
                    end else begin
                        puck_x <= new_x[9:0]; vx <= new_vx;
                    end
                    // end walls do the same for y and vy. a corner can reverse both
                    if (new_y <= TOP_Y) begin
                        puck_y <= 10'd41;
                        vy <= (new_vy < 0) ? -new_vy : new_vy;
                    end else if (new_y >= BOTTOM_Y) begin
                        puck_y <= 10'd439;
                        vy <= (new_vy > 0) ? -new_vy : new_vy;
                    end else begin
                        puck_y <= new_y[9:0]; vy <= new_vy;
                    end
                end
            end
        end
    end
endmodule

// check one paddle and work out where the puck goes after a hit
module paddle_hit (
    // proposed x and y of the puck's centre after one step, before any bounce
    input wire signed [11:0] px, input wire signed [11:0] py,
    // current x and y of the centre of the paddle being checked
    input wire [9:0] cx, input wire [9:0] cy,
    // incoming horizontal and vertical velocity in pixels per frame
    // positive vx goes right, and positive vy goes down
    input wire signed [5:0] vx, input wire signed [5:0] vy,
    // speed away from the paddle after a hit, set to 3 or 4 by sw0
    input wire [2:0] speed,
    // fallback vertical direction when the hit gives no clear direction
    // 1 means up for the player paddle, and 0 means down for the cpu paddle
    input wire default_up,
    output wire hit,
    output reg signed [11:0] out_x, output reg signed [11:0] out_y,
    output reg signed [5:0] out_vx, output reg signed [5:0] out_vy
);
    wire signed [11:0] pad_x = {2'b00, cx};
    wire signed [11:0] pad_y = {2'b00, cy};
    // dx and dy say how far the proposed puck centre is from the paddle centre
    // a negative offset puts the puck to the left or above the paddle
    wire signed [11:0] dx = px - pad_x;
    wire signed [11:0] dy = py - pad_y;
    // use the absolute distances to check for contact on each axis
    wire signed [11:0] adx = (dx < 0) ? -dx : dx;
    wire signed [11:0] ady = (dy < 0) ? -dy : dy;
    // make the speed signed so it can be negated for a bounce up or left
    wire signed [5:0] s = {3'b000, speed};

    // the two boxes touch when the centres are within 18 + 6 pixels on both axes
    assign hit = (adx <= 24) && (ady <= 24);

    // calculate a bounce without waiting for a clock. the caller uses it only on a hit
    always @(*) begin
        // the larger offset picks the hit side. a tie uses the top or bottom side
        
        // top/bottom hit
        if (ady >= adx) begin
            // a distance of 25 puts the puck one pixel past the 24-pixel hit area
            // keep the proposed x position and use the selected speed to move up or down
            if (dy < 0 || (dy == 0 && default_up)) begin
                out_y = pad_y - 12'sd25; out_vy = -s;
            end else begin
                out_y = pad_y + 12'sd25; out_vy = s;
            end
            out_x = px;
            
            // beyond 8 pixels from the middle, angle left or right at 4 pixels per frame
            // near the middle, keep the horizontal direction at 1 pixel per frame
            // if there was no horizontal movement, nudge the puck right
            if (dx < -8) out_vx = -6'sd4;  //puck hit left of centre on top/bottom
            else if (dx > 8) out_vx = 6'sd4; // puck hit right of centre on top/bottom
            else out_vx = (vx < 0) ? -6'sd1 : 6'sd1;  //puck hit near centre on top/bottom
        end else begin
            // for a side hit, move x just outside the hit area and keep the proposed y
            // use the selected speed to move away from the paddle left or right
            if (dx < 0) begin
                out_x = pad_x - 12'sd25; out_vx = -s;
            end else begin
                out_x = pad_x + 12'sd25; out_vx = s;
            end
            out_y = py;
            // off-centre hits angle up or down faster than hits near the middle
            // near the middle, keep the incoming vertical direction if there is one
            // if the puck was moving straight sideways, use the paddle's default direction
            if (dy < -8) out_vy = -6'sd4;
            else if (dy > 8) out_vy = 6'sd4;
            else if (vy != 0) out_vy = (vy < 0) ? -6'sd1 : 6'sd1;
            else out_vy = default_up ? -6'sd1 : 6'sd1;
        end
    end
endmodule
