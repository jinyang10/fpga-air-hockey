`timescale 1ns/1ps
// Tests the game flow FSM, scoring and goal LED effect.
module tb_game_fsm;
    reg clk=0;
    always #10 clk=~clk;
    reg reset_n=0, action=0, pg=0, cg=0;
    wire [2:0] state, ps, cs;
    wire paused, serve_pulse, play_enable, goal_done;
    wire [1:0] winner;
    wire [9:0] leds;
    wire goal_event=pg|cg;
    game_fsm fsm(clk,reset_n,action,goal_event,goal_done,ps,cs,
                 state,paused,serve_pulse,play_enable);
    scoreboard scores(clk,reset_n,pg,cg,ps,cs,winner);
    goal_effect #(.HOLD_CYCLES(8), .FLASH_CYCLES(2)) fx (
        clk,reset_n,goal_event,goal_done,leds);

    // Helper tasks
    task pulse_action;
        begin @(negedge clk); action=1; @(negedge clk); action=0; end
    endtask
    task goal_player;
        begin @(negedge clk); pg=1; @(negedge clk); pg=0; end
    endtask
    task expect_state;
        input [2:0] target;
        begin
            if(state!==target) begin
                $display("FAIL FSM expected state %d, got %d",target,state);
                $fatal(1);
            end
        end
    endtask
    integer i;

    // Test sequence
    initial begin
        repeat(3) @(negedge clk); reset_n=1;
        expect_state(0);
        pulse_action; expect_state(1);
        pulse_action; expect_state(2);
        if(!play_enable) $fatal(1,"active play_enable missing");
        pulse_action;
        if(!paused||play_enable) $fatal(1,"pause toggle did not freeze play");
        pulse_action;
        if(paused||!play_enable) $fatal(1,"resume failed");
        for(i=1;i<=5;i=i+1) begin
            goal_player;
            expect_state(3);
            repeat(12) @(negedge clk);
            if(ps!==i) $fatal(1,"player score expected %0d, got %0d",i,ps);
            if(i<5) begin
                expect_state(1);
                pulse_action; expect_state(2);
            end else begin expect_state(4); end
        end
        if(winner!==2'd1) $fatal(1,"winner expected player");
        pulse_action; expect_state(4);
        @(negedge clk); reset_n=0;
        repeat(2) @(negedge clk);
        if(ps!==0||cs!==0||state!==0) $fatal(1,"reset failed");
        $display("PASS tb_game_fsm (5 scores, pause, win, reset)");
        $finish;
    end
endmodule
