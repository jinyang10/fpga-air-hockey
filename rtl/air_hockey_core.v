// Game logic: connects the game FSM, scoring, paddles and puck physics.
module air_hockey_core #(
    parameter integer GOAL_HOLD_CYCLES = 100000000,
    parameter integer FLASH_CYCLES = 6250000
)(
    input wire clk, input wire reset_n, input wire frame_tick,
    input wire action_pulse, input wire [9:0] sw,
    input wire [11:0] joystick_x, input wire [11:0] joystick_y,
    input wire joystick_valid_x, input wire joystick_valid_y,
    output wire [9:0] player_x, output wire [9:0] player_y,
    output wire [9:0] cpu_x, output wire [9:0] cpu_y,
    output wire [9:0] puck_x, output wire [9:0] puck_y,
    output wire [2:0] state, output wire paused,
    output wire [2:0] player_score, output wire [2:0] cpu_score,
    output wire [1:0] winner, output wire [9:0] goal_leds,
    output wire player_goal, output wire cpu_goal,
    output wire play_enable
);
    wire serve_pulse, goal_done;
    wire [1:0] tracking_state;
    wire signed [5:0] vx, vy;
    wire calibrated;
    wire goal_pulse = player_goal | cpu_goal;
    game_fsm u_game (
        .clk(clk), .reset_n(reset_n), .action_pulse(action_pulse),
        .goal_pulse(goal_pulse), .goal_done(goal_done),
        .player_score(player_score), .cpu_score(cpu_score),
        .state(state), .paused(paused),
        .serve_pulse(serve_pulse), .play_enable(play_enable)
    );
    scoreboard u_scores (
        .clk(clk), .reset_n(reset_n),
        .player_goal(player_goal), .cpu_goal(cpu_goal),
        .player_score(player_score), .cpu_score(cpu_score), .winner(winner)
    );
    goal_effect #(.HOLD_CYCLES(GOAL_HOLD_CYCLES),
                  .FLASH_CYCLES(FLASH_CYCLES)) u_goal_effect (
        .clk(clk), .reset_n(reset_n), .goal_pulse(goal_pulse),
        .goal_done(goal_done), .leds(goal_leds)
    );
    joystick_paddle u_player (
        .clk(clk), .reset_n(reset_n), .frame_tick(frame_tick),
        .adc_x(joystick_x), .adc_y(joystick_y),
        .valid_x(joystick_valid_x), .valid_y(joystick_valid_y),
        .invert_x(sw[7]), .invert_y(sw[6]), .paddle_x(player_x), .paddle_y(player_y),
        .calibrated(calibrated)
    );
    opponent_fsm u_cpu (
        .clk(clk), .reset_n(reset_n), .frame_tick(frame_tick),
        .play_enable(play_enable), .fast_cpu(sw[1]),
        .puck_x(puck_x), .puck_y(puck_y),
        .cpu_x(cpu_x), .cpu_y(cpu_y), .tracking_state(tracking_state)
    );
    puck_physics u_puck (
        .clk(clk), .reset_n(reset_n), .frame_tick(frame_tick),
        .play_enable(play_enable), .serve_pulse(serve_pulse),
        .fast_puck(sw[0]), .player_x(player_x), .player_y(player_y),
        .cpu_x(cpu_x), .cpu_y(cpu_y), .puck_x(puck_x), .puck_y(puck_y),
        .vx(vx), .vy(vy), .player_goal(player_goal), .cpu_goal(cpu_goal)
    );
endmodule
