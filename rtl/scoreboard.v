// keep score until either side reaches five
module scoreboard (
    input wire clk, input wire reset_n,
    input wire player_goal, input wire cpu_goal,
    output reg [2:0] player_score, output reg [2:0] cpu_score,
    output wire [1:0] winner
);
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin player_score <= 3'd0; cpu_score <= 3'd0; end
        // only add a point when exactly one side scored and the game is still going
        else if (player_goal && !cpu_goal && player_score < 3'd5 && cpu_score < 3'd5)
            player_score <= player_score + 1'b1;
        else if (cpu_goal && !player_goal && player_score < 3'd5 && cpu_score < 3'd5)
            cpu_score <= cpu_score + 1'b1;
    end
    // 0 means no winner, 1 means player, and 2 means cpu
    assign winner = (player_score == 3'd5) ? 2'd1 :
                    (cpu_score == 3'd5) ? 2'd2 : 2'd0;
endmodule
