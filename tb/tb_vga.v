`timescale 1ns/1ps
// Tests the VGA sync timing and frame tick.
module tb_vga;
    reg clk=0;
    always #10 clk=~clk;
    reg reset_n=0;
    wire [9:0] x,y;
    wire visible,hs,vs,ft;
    vga_timing uut(clk,reset_n,x,y,visible,hs,vs,ft);
    integer n, h_seen, v_seen, frame_seen;
    initial begin
        repeat(3) @(negedge clk); reset_n=1;
        h_seen=0; v_seen=0; frame_seen=0;
        for(n=0;n<840005;n=n+1) begin
            @(negedge clk);
            if(x==660 && y==0 && !hs) h_seen=1;
            if(x==660 && y==490 && !vs) v_seen=1;
            if(ft) frame_seen=frame_seen+1;
        end
        if(!h_seen||!v_seen||frame_seen!=1)
            $fatal(1,"VGA timing bad: h=%0d v=%0d frame=%0d",h_seen,v_seen,frame_seen);
        $display("PASS tb_vga (800x525, H/V sync, one frame tick)");
        $finish;
    end
endmodule
