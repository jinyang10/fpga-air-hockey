// Top-level DE10-Lite integration: connects the joystick ADC, game logic,
// VGA output and seven-segment displays.
module de10_lite_top (
    input wire MAX10_CLK1_50,
    input wire ADC_CLK_10,
    input wire [1:0] KEY,
    input wire [9:0] SW,
    input wire [0:0] ARDUINO_IO,
    output wire [9:0] LEDR,
    output wire [7:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5,
    output wire [3:0] VGA_R, VGA_G, VGA_B,
    output wire VGA_HS, VGA_VS
);
    // Reset and start/serve button
    wire reset_n = KEY[0];
    wire button_n = KEY[1] & ARDUINO_IO[0];
    wire action_pulse;
    button_debounce u_button (
        .clk(MAX10_CLK1_50), .reset_n(reset_n),
        .button_n(button_n), .press_pulse(action_pulse)
    );

    // VGA timing
    wire [9:0] x, y;
    wire visible, frame_tick;
    vga_timing u_vga (
        .clk(MAX10_CLK1_50), .reset_n(reset_n), .x(x), .y(y),
        .visible(visible), .hsync_n(VGA_HS), .vsync_n(VGA_VS),
        .frame_tick(frame_tick)
    );

    // Joystick sampling
    wire        cmd_valid, cmd_sop, cmd_eop, cmd_ready;
    wire [4:0]  cmd_channel;
    wire        response_valid;
    wire [4:0]  response_channel;
    wire [11:0] response_data;

    wire [11:0] joystick_x, joystick_y;
    wire [11:0] raw_x, raw_y;
    wire        joystick_valid_x, joystick_valid_y;
    adc_capture u_capture (
        .clk(MAX10_CLK1_50), .reset_n(reset_n),
        .cmd_valid(cmd_valid), .cmd_channel(cmd_channel),
        .cmd_sop(cmd_sop), .cmd_eop(cmd_eop), .cmd_ready(cmd_ready),
        .response_valid(response_valid),
        .response_channel(response_channel), .response_data(response_data),
        .sample_x(joystick_x), .sample_y(joystick_y),
        .valid_x(joystick_valid_x), .valid_y(joystick_valid_y),
        .raw_x(raw_x), .raw_y(raw_y)
    );

`ifdef USE_REAL_ADC
    // On-chip ADC and its clock
    wire adc_pll_clk, adc_pll_locked;
    adc_pll u_adc_pll (
        .inclk0(ADC_CLK_10), .areset(~reset_n),
        .c0(adc_pll_clk), .locked(adc_pll_locked)
    );
    wire response_sop, response_eop;
    adc_qsys u_adc (
        .clock_clk(MAX10_CLK1_50),
        .reset_sink_reset_n(reset_n),
        .adc_pll_clock_clk(adc_pll_clk),
        .adc_pll_locked_export(adc_pll_locked),
        .command_valid(cmd_valid),
        .command_channel(cmd_channel),
        .command_startofpacket(cmd_sop),
        .command_endofpacket(cmd_eop),
        .command_ready(cmd_ready),
        .response_valid(response_valid),
        .response_channel(response_channel),
        .response_data(response_data),
        .response_startofpacket(response_sop),
        .response_endofpacket(response_eop)
    );
`else
    // Switch-controlled stand-in for the ADC, for testing without the joystick
    reg        demo_valid;
    reg [4:0]  demo_channel;
    assign cmd_ready        = 1'b1;
    assign response_valid   = demo_valid;
    assign response_channel = demo_channel;
    assign response_data    = (demo_channel == 5'd2) ?
        (SW[4] ? 12'd700 : SW[5] ? 12'd3400 : 12'd2048) :
        (SW[2] ? 12'd700 : SW[3] ? 12'd3400 : 12'd2048);
    always @(posedge MAX10_CLK1_50 or negedge reset_n) begin
        if (!reset_n) begin
            demo_valid <= 1'b0; demo_channel <= 5'd1;
        end else begin
            demo_valid <= cmd_valid && cmd_ready;
            if (cmd_valid && cmd_ready) demo_channel <= cmd_channel;
        end
    end
`endif

    // Game logic and VGA drawing
    wire [9:0] player_x, player_y, cpu_x, cpu_y, puck_x, puck_y;
    wire [2:0] state, player_score, cpu_score;
    wire paused, player_goal, cpu_goal, play_enable;
    wire [1:0] winner;
    air_hockey_core u_core (
        .clk(MAX10_CLK1_50), .reset_n(reset_n), .frame_tick(frame_tick),
        .action_pulse(action_pulse), .sw(SW),
        .joystick_x(joystick_x), .joystick_y(joystick_y),
        .joystick_valid_x(joystick_valid_x), .joystick_valid_y(joystick_valid_y),
        .player_x(player_x), .player_y(player_y),
        .cpu_x(cpu_x), .cpu_y(cpu_y), .puck_x(puck_x), .puck_y(puck_y),
        .state(state), .paused(paused),
        .player_score(player_score), .cpu_score(cpu_score),
        .winner(winner), .goal_leds(LEDR),
        .player_goal(player_goal), .cpu_goal(cpu_goal),
        .play_enable(play_enable)
    );
    vga_renderer u_renderer (
        .x(x),.y(y),.visible(visible),
        .player_x(player_x),.player_y(player_y),
        .cpu_x(cpu_x),.cpu_y(cpu_y),
        .puck_x(puck_x),.puck_y(puck_y),
        .state(state),.paused(paused),.winner(winner),
        .r(VGA_R),.g(VGA_G),.b(VGA_B)
    );

    // Score and ADC debug displays
    hex7seg h0({1'b0,player_score}, HEX0);
    hex7seg h5({1'b0,cpu_score}, HEX5);
    wire [11:0] debug_value = SW[8] ? raw_y : raw_x;
    wire [7:0] debug_h1, debug_h2, debug_h3;
    hex7seg h1(debug_value[3:0], debug_h1);
    hex7seg h2(debug_value[7:4], debug_h2);
    hex7seg h3(debug_value[11:8], debug_h3);
    assign HEX1 = SW[9] ? debug_h1 : 8'hFF;
    assign HEX2 = SW[9] ? debug_h2 : 8'hFF;
    assign HEX3 = SW[9] ? debug_h3 : 8'hFF;
    assign HEX4 = 8'hFF;
endmodule
