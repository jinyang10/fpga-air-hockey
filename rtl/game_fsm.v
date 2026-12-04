// Game flow state machine: start screen, serve, play/pause, goal and game over.
module game_fsm (
    input wire clk, input wire reset_n, input wire action_pulse,
    input wire goal_pulse, input wire goal_done,
    input wire [2:0] player_score, input wire [2:0] cpu_score,
    output reg [2:0] state, output reg paused,
    output reg serve_pulse, output wire play_enable
);
    localparam IDLE_START=3'd0, SERVE_PUCK=3'd1, PLAY_ACTIVE=3'd2,
               GOAL_SCORED=3'd3, GAME_OVER=3'd4;
    assign play_enable = (state == PLAY_ACTIVE) && !paused;
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            state <= IDLE_START;
            paused <= 1'b0;
            serve_pulse <= 1'b0;
        end else begin
            serve_pulse <= 1'b0;
            case (state)
                IDLE_START: if (action_pulse) state <= SERVE_PUCK;
                SERVE_PUCK: if (action_pulse) begin
                    state <= PLAY_ACTIVE;
                    paused <= 1'b0;
                    serve_pulse <= 1'b1;
                end
                PLAY_ACTIVE: begin
                    if (goal_pulse && !paused) begin
                        state <= GOAL_SCORED;
                        paused <= 1'b0;
                    end else if (action_pulse) paused <= !paused;
                end
                GOAL_SCORED: if (goal_done) begin
                    if (player_score >= 3'd5 || cpu_score >= 3'd5)
                        state <= GAME_OVER;
                    else
                        state <= SERVE_PUCK;
                end
                GAME_OVER: begin end
                default: begin state <= IDLE_START; paused <= 1'b0; end
            endcase
        end
    end
endmodule
