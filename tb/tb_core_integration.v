`timescale 1ns/1ps
// Tests the full game logic together, from start through to a win.
module tb_core_integration;
    reg clk=0;
    always #10 clk=~clk;
    reg reset_n=0, frame_tick=0,action=0;
    reg [9:0] sw=0;
    reg [11:0] ax=2048,ay=2048;
    reg avx=0,avy=0;
    wire [9:0] player_x,player_y,cpu_x,cpu_y,puck_x,puck_y,leds;
    wire [2:0] state,ps,cs;
    wire paused,pg,cg,play;
    wire [1:0] winner;
    air_hockey_core #(.GOAL_HOLD_CYCLES(6),.FLASH_CYCLES(2)) dut (
        .clk(clk),.reset_n(reset_n),.frame_tick(frame_tick),
        .action_pulse(action),.sw(sw),
        .joystick_x(ax),.joystick_y(ay),
        .joystick_valid_x(avx),.joystick_valid_y(avy),
        .player_x(player_x),.player_y(player_y),
        .cpu_x(cpu_x),.cpu_y(cpu_y),
        .puck_x(puck_x),.puck_y(puck_y),
        .state(state),.paused(paused),
        .player_score(ps),.cpu_score(cs),.winner(winner),
        .goal_leds(leds),.player_goal(pg),.cpu_goal(cg),
        .play_enable(play)
    );

    // Helper tasks
    task press;
        begin @(negedge clk);action=1;
              @(negedge clk);action=0; end
    endtask
    task frame;
        begin @(negedge clk);frame_tick=1;
              @(negedge clk);frame_tick=0; end
    endtask
    integer i;

    // Test sequence
    initial begin
        repeat(3) @(negedge clk);reset_n=1;
        @(negedge clk);avx=1; avy=1;
        @(negedge clk);avx=0; avy=0;
        press; press;
        if(state!=2||!play) $fatal(1,"integration: failed to enter play");
        ax=3500; ay=3500;
        @(negedge clk);avx=1;avy=1;
        @(negedge clk);avx=0;avy=0;
        frame;
        if(player_x<=320||player_y<=390) $fatal(1,"joystick integration failed");
        for(i=1;i<=5;i=i+1) begin
            @(negedge clk);
            dut.u_puck.puck_x=10'd320; dut.u_puck.puck_y=10'd43;
            dut.u_puck.vx=6'sd0; dut.u_puck.vy=-6'sd3;
            frame;
            @(negedge clk);
            if(state!=3) $fatal(1,"integration: goal FSM missing");
            repeat(10) @(negedge clk);
            if(ps!=i) $fatal(1,"integration: score %0d != %0d",ps,i);
            if(i<5) begin
                if(state!=1) $fatal(1,"integration: missing serve after goal");
                press; if(state!=2) $fatal(1,"integration: serve again failed");
            end
        end
        if(state!=4 || winner!=1) $fatal(1,"integration: win condition failed");
        $display("PASS tb_core_integration (virtual joystick, 5 goals, complete game FSM)");
        $finish;
    end
endmodule
