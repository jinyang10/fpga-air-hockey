// Draws the rink, paddles, puck and text for each pixel.
module vga_renderer (
    input wire [9:0] x, input wire [9:0] y, input wire visible,
    input wire [9:0] player_x, input wire [9:0] player_y,
    input wire [9:0] cpu_x, input wire [9:0] cpu_y,
    input wire [9:0] puck_x, input wire [9:0] puck_y,
    input wire [2:0] state, input wire paused, input wire [1:0] winner,
    output reg [3:0] r, output reg [3:0] g, output reg [3:0] b
);
    // Object shapes
    wire [10:0] player_dx = (x >= player_x) ? x-player_x : player_x-x;
    wire [10:0] player_dy = (y >= player_y) ? y-player_y : player_y-y;
    wire [10:0] cpu_dx = (x >= cpu_x) ? x-cpu_x : cpu_x-x;
    wire [10:0] cpu_dy = (y >= cpu_y) ? y-cpu_y : cpu_y-y;
    wire [10:0] puck_dx = (x >= puck_x) ? x-puck_x : puck_x-x;
    wire [10:0] puck_dy = (y >= puck_y) ? y-puck_y : puck_y-y;
    wire player_hit = (player_dx <= 18) && (player_dy <= 18) &&
                      (player_dx + player_dy <= 29);
    wire cpu_hit = (cpu_dx <= 18) && (cpu_dy <= 18) &&
                   (cpu_dx + cpu_dy <= 29);
    wire puck_hit = (puck_dx <= 6) && (puck_dy <= 6) &&
                    (puck_dx + puck_dy <= 9);
    // Text messages for each game state
    reg [2:0] title_id, subtitle_id;
    wire title_lit, subtitle_lit;
    vga_text #(.START_X(214),.START_Y(213)) u_title (
        .x(x), .y(y), .message_id(title_id), .lit(title_lit)
    );
    vga_text #(.START_X(214),.START_Y(248)) u_subtitle (
        .x(x), .y(y), .message_id(subtitle_id), .lit(subtitle_lit)
    );
    always @(*) begin
        title_id=3'd0; subtitle_id=3'd0;
        case (state)
            3'd0: begin title_id=3'd1; subtitle_id=3'd2; end
            3'd1: subtitle_id=3'd3;
            3'd2: if (paused) title_id=3'd4;
            3'd4: begin
                title_id=3'd5;
                if (winner==2'd1) subtitle_id=3'd6;
                else if (winner==2'd2) subtitle_id=3'd7;
            end
            default: begin end
        endcase
    end
    // Pixel colour
    always @(*) begin
        r=0; g=0; b=0;
        if (visible) begin
            r=4'h0; g=4'h1; b=4'h3;
            if (x>=45 && x<=595 && y>=35 && y<=445) begin
                r=4'h0; g=4'h3; b=4'h4;
            end
            if (((x>=43 && x<=47) || (x>=593 && x<=597)) && y>=33 && y<=447)
                begin r=4'h8; g=4'hF; b=4'hF; end
            if ((y>=33 && y<=37 || y>=443 && y<=447) && x>=43 && x<=597)
                begin r=4'h8; g=4'hF; b=4'hF; end
            if ((y>=238 && y<=241) && x>=45 && x<=595)
                begin r=4'h2; g=4'h9; b=4'hB; end
            if (x>=313 && x<=327 && y>=232 && y<=248)
                begin r=4'h1; g=4'h6; b=4'h7; end
            if (x>=260 && x<=380 &&(y>=33 && y<=37 || y>=443 && y<=447))
                begin r=4'hF; g=4'hA; b=4'h1; end
            if (player_hit) begin r=4'h1; g=4'h7; b=4'hF; end
            if (cpu_hit) begin r=4'hF; g=4'h3; b=4'h3; end
            if (puck_hit) begin r=4'hF; g=4'hF; b=4'h1; end
            if (title_lit || subtitle_lit)
                begin r=4'hF; g=4'hF; b=4'hF; end
        end
    end
endmodule
