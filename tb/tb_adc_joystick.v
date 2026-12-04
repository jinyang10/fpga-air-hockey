`timescale 1ns/1ps
// Tests the joystick ADC sampler and player paddle control.
module tb_adc_joystick;
    reg clk=0;
    always #10 clk=~clk;
    reg reset_n=0, frame_tick=0, inv_x=0;

    // ADC model and design under test
    wire cmd_valid, cmd_sop, cmd_eop, cmd_ready;
    wire [4:0] cmd_ch, rsp_ch;
    wire rsp_valid, rsp_sop, rsp_eop;
    wire [11:0] rsp_data;
    adc_qsys #(.CONV_CYCLES(8)) adc (
        .clock_clk(clk), .reset_sink_reset_n(reset_n),
        .adc_pll_clock_clk(clk), .adc_pll_locked_export(1'b1),
        .command_valid(cmd_valid), .command_channel(cmd_ch),
        .command_startofpacket(cmd_sop), .command_endofpacket(cmd_eop),
        .command_ready(cmd_ready),
        .response_valid(rsp_valid), .response_channel(rsp_ch), .response_data(rsp_data),
        .response_startofpacket(rsp_sop), .response_endofpacket(rsp_eop));

    wire [11:0] x, y, rx, ry;
    wire vx, vy, calibrated;
    wire [9:0] px, py;
    adc_capture #(.SETTLE_PAIRS(16)) cap (
        .clk(clk), .reset_n(reset_n),
        .cmd_valid(cmd_valid), .cmd_channel(cmd_ch), .cmd_sop(cmd_sop), .cmd_eop(cmd_eop),
        .cmd_ready(cmd_ready), .response_valid(rsp_valid), .response_channel(rsp_ch),
        .response_data(rsp_data), .sample_x(x), .sample_y(y),
        .valid_x(vx), .valid_y(vy), .raw_x(rx), .raw_y(ry));
    joystick_paddle js (
        .clk(clk), .reset_n(reset_n), .frame_tick(frame_tick),
        .adc_x(x), .adc_y(y), .valid_x(vx), .valid_y(vy),
        .invert_x(inv_x), .invert_y(1'b0),
        .paddle_x(px), .paddle_y(py), .calibrated(calibrated));

    // Channel request counters
    integer n_x=0, n_y=0;
    always @(posedge clk) if (cmd_valid && cmd_ready) begin
        if (cmd_ch==5'd1) n_x=n_x+1; else if (cmd_ch==5'd2) n_y=n_y+1;
        else $fatal(1,"unexpected ADC channel %0d", cmd_ch);
    end

    // Helper tasks
    task frame;
        begin @(negedge clk); frame_tick=1;
              @(negedge clk); frame_tick=0; end
    endtask
    task settle;
        begin repeat(40*2*12) @(negedge clk); end
    endtask

    // Test sequence
    initial begin
        adc.ch_value[1]=12'd1340; adc.ch_value[2]=12'd1365;
        repeat(3) @(negedge clk); reset_n=1;
        repeat(5*12) @(negedge clk);
        if (calibrated) $fatal(1,"calibrated before the filter settled");
        settle;
        if (!calibrated) $fatal(1,"calibration never completed");
        if (js.center_x!=12'd1340 || js.center_y!=12'd1365)
            $fatal(1,"centre %0d/%0d, expected 1340/1365", js.center_x, js.center_y);
        if (n_x<10 || n_y<10 || (n_x-n_y)>1 || (n_y-n_x)>1)
            $fatal(1,"channels not alternating: X=%0d Y=%0d", n_x, n_y);
        if (rx!=12'd1340 || ry!=12'd1365) $fatal(1,"raw debug values wrong");

        frame; if (px!=320 || py!=390) $fatal(1,"paddle drifted at rest");
        adc.ch_value[1]=12'd1440;
        settle; frame;
        if (px!=320) $fatal(1,"dead zone failed: px=%0d", px);

        adc.ch_value[1]=12'd2690;
        adc.ch_value[2]=12'd5;
        settle; frame;
        if (px!=326 || py!=384) $fatal(1,"expected 326/384, got %0d/%0d", px, py);

        inv_x=1; frame;
        if (px!=320) $fatal(1,"invert_x failed: px=%0d", px);

        inv_x=0;
        repeat(120) frame;
        if (px>576 || py<265) $fatal(1,"paddle went outside rink");
        $display("PASS tb_adc_joystick (sampling FSM, filter settle, centre, dead zone, speed, invert, bounds)");
        $finish;
    end
endmodule
