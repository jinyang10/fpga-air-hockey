// 640x480 VGA sync generator with pixel coordinates and a once-per-frame tick.
// H_SHIFT and X_SHIFT can move the picture horizontally if needed.
module vga_timing #(parameter H_SHIFT = 0, parameter X_SHIFT = 0) (
    input wire clk, input wire reset_n,
    output wire [9:0] x, output reg [9:0] y,
    output wire visible, output wire hsync_n, output wire vsync_n,
    output reg frame_tick
);
    reg pixel_half;
    reg [9:0] hc;
    assign x = hc + X_SHIFT;
    assign visible = (hc < 10'd640) && (y < 10'd480);
    assign hsync_n = !((hc >= 10'd656 + H_SHIFT) && (hc < 10'd752 + H_SHIFT));
    assign vsync_n = !((y >= 10'd490) && (y < 10'd492));

    // Horizontal and vertical counters
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            pixel_half <= 0; hc <= 0; y <= 0; frame_tick <= 0;
        end else begin
            pixel_half <= ~pixel_half;
            frame_tick <= 0;
            if (pixel_half) begin
                if (hc == 10'd799) begin
                    hc <= 0;
                    if (y == 10'd524) begin
                        y <= 0;
                        frame_tick <= 1;
                    end else y <= y + 1'b1;
                end else hc <= hc + 1'b1;
            end
        end
    end
endmodule
