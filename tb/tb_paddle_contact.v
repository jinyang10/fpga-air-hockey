`timescale 1ns/1ps
// Tests puck-paddle collisions from all directions, including own goals.
module tb_paddle_contact;
    reg clk=0;
    always #10 clk=~clk;
    reg reset_n=0, frame_tick=0, play=0, serve=0, fast_puck=0;
    reg [9:0] player_x=320, player_y=390;
    reg [9:0] cpu_x=320, cpu_y=100;
    wire [9:0] puck_x, puck_y;
    wire signed [5:0] vx, vy;
    wire pg, cg;
    puck_physics puck(clk,reset_n,frame_tick,play,serve,fast_puck,
                      player_x,player_y,cpu_x,cpu_y,
                      puck_x,puck_y,vx,vy,pg,cg);
    // Helper tasks
    task frame;
        begin @(negedge clk); frame_tick=1;
              @(negedge clk); frame_tick=0; end
    endtask
    task place(input [9:0] x, input [9:0] y,
               input signed [5:0] nvx, input signed [5:0] nvy);
        begin @(negedge clk);
              puck.puck_x=x; puck.puck_y=y; puck.vx=nvx; puck.vy=nvy; end
    endtask
    integer i, dxp, dyp;
    // Test sequence
    initial begin
        repeat(3) @(negedge clk); reset_n=1; play=1;

        place(320, 416, 6'sd0, -6'sd3);
        frame;
        if (vy <= 0) $fatal(1,"behind hit: vy=%0d, expected down", vy);
        if (puck_y <= player_y) $fatal(1,"behind hit: puck jumped above paddle (y=%0d)", puck_y);

        place(345, 390, -6'sd3, 6'sd0);
        frame;
        if (vx <= 0) $fatal(1,"side hit: vx=%0d, expected right", vx);
        if (vy == 0) $fatal(1,"side hit: vy stuck at 0");

        place(320, 364, 6'sd0, 6'sd3);
        frame;
        if (vy >= 0) $fatal(1,"front hit: vy=%0d, expected up", vy);
        if (puck_y >= player_y) $fatal(1,"front hit: puck ended below paddle");

        place(305, 405, 6'sd1, -6'sd1);
        frame;
        if (vx >= 0 || vy <= 0) $fatal(1,"diagonal hit: v=(%0d,%0d)", vx, vy);

        player_y=330;
        place(320, 352, 6'sd0, 6'sd3);
        for (i=0; i<12; i=i+1) begin
            frame;
            if (puck_y <= player_y)
                $fatal(1,"push-back glitch: puck y=%0d not below paddle y=%0d (frame %0d)",
                       puck_y, player_y, i);
            dxp = puck_x - player_x; dyp = puck_y - player_y;
            if (dxp*dxp + dyp*dyp < 23*23)
                $fatal(1,"puck left overlapping paddle (frame %0d)", i);
            if (player_y < 420) player_y = player_y + 6;
        end

        player_y=425;
        place(320, 437, 6'sd0, -6'sd1);
        frame;
        if (!cg || pg) $fatal(1,"own goal not scored (cg=%0d pg=%0d)", cg, pg);

        player_y=390;
        place(320, 76, 6'sd0, 6'sd2);
        frame;
        if (vy >= 0) $fatal(1,"cpu behind hit: vy=%0d, expected up", vy);

        place(320, 126, 6'sd0, -6'sd3);
        frame;
        if (vy <= 0) $fatal(1,"cpu front hit: vy=%0d, expected down", vy);

        $display("PASS tb_paddle_contact (behind, side, front, diagonal, push-back, own goal, cpu)");
        $finish;
    end
endmodule
