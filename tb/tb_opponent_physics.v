`timescale 1ns/1ps
// Tests computer paddle tracking, serving and goal detection.
module tb_opponent_physics;
    reg clk=0;
    always #10 clk=~clk;
    reg reset_n=0, frame_tick=0, play=0, fast_cpu=0;
    reg serve=0, fast_puck=0;
    reg [9:0] player_x=320, player_y=390;
    reg [9:0] target_x=540, target_y=150;
    wire [9:0] cpu_x, cpu_y, puck_x,puck_y;
    wire [1:0] tracking_state;
    wire signed [5:0] vx,vy;
    wire pg,cg;
    opponent_fsm cpu(clk,reset_n,frame_tick,play,fast_cpu,
                     target_x,target_y,cpu_x,cpu_y,tracking_state);
    puck_physics puck(clk,reset_n,frame_tick,play,serve,fast_puck,
                      player_x,player_y,cpu_x,cpu_y,
                      puck_x,puck_y,vx,vy,pg,cg);
    task frame;
        begin @(negedge clk); frame_tick=1;
              @(negedge clk); frame_tick=0; end
    endtask
    integer i;

    // Test sequence
    initial begin
        repeat(3) @(negedge clk); reset_n=1; play=1;
        for(i=0;i<50;i=i+1) frame;
        if(cpu_x<=320 || cpu_y<=100) $fatal(1,"CPU failed to track puck");
        fast_cpu=1;
        for(i=0;i<50;i=i+1) frame;
        if(cpu_x!=540 || cpu_y!=120) $fatal(1,"CPU target wrong %0d/%0d",cpu_x,cpu_y);
        @(negedge clk); serve=1; @(negedge clk); serve=0;
        frame;
        if(puck_x==320 && puck_y==240) $fatal(1,"puck did not move after serve");
        @(negedge clk);
        puck.puck_x=10'd315; puck.puck_y=10'd43;
        puck.vx=6'sd0; puck.vy=-6'sd3;
        frame;
        if(!pg||cg) $fatal(1,"player top-goal pulse missing");
        @(negedge clk);
        if(pg) $fatal(1,"goal pulse lasted more than one cycle");
        @(negedge clk); serve=1; @(negedge clk); serve=0;
        @(negedge clk);
        puck.puck_x=10'd315; puck.puck_y=10'd437;
        puck.vx=6'sd0; puck.vy=6'sd3;
        frame;
        if(!cg||pg) $fatal(1,"cpu bottom-goal pulse missing");
        @(negedge clk);
        if(cg) $fatal(1,"CPU goal pulse lasted more than one cycle");
        $display("PASS tb_opponent_physics (tracking, serve, both goals)");
        $finish;
    end
endmodule
