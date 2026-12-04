// when either side scores, alternate between two led patterns for 2 seconds
// then turn off the leds and pulse goal_done for one clock to tell the game controller
module goal_effect #(
    // at 50 mhz, 100 million clock cycles is 2 seconds
    parameter integer HOLD_CYCLES = 100000000,
    // switch patterns every 0.125 seconds at 50 mhz
    parameter integer FLASH_CYCLES = 6250000
) (
    // clk is the board clock. reset_n goes low when key0 is pressed
    // goal_pulse is high for one clock when the player or cpu scores
    input wire clk, input wire reset_n, input wire goal_pulse,
    // goal_done lets the game controller leave the goal screen
    // each bit of leds controls one red led on the board
    output reg goal_done, output reg [9:0] leds
);
    // stays high while the celebration is running
    reg active;
    // count all the clocks since the effect started
    reg [31:0] hold_count;
    // start this count over every time the pattern changes
    reg [31:0] flash_count;
    // 0 lights the odd-numbered leds, and 1 lights the even-numbered leds
    reg phase;
    // update on the rising clock edge or reset immediately when reset_n falls
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            // clear both timers and turn off the leds when reset goes low
            active <= 0; hold_count <= 0; flash_count <= 0;
            phase <= 0; goal_done <= 0; leds <= 0;
        end else begin
            // clear the done signal by default so it lasts only one clock
            goal_done <= 0;
            // start on a goal only if a celebration isn't already running
            if (goal_pulse && !active) begin
                // restart both timers and light every other led right away
                active <= 1; hold_count <= 0; flash_count <= 0;
                phase <= 0; leds <= 10'b1010101010;
            end else if (active) begin
                // the count starts at zero, so the last count is one less than the limit
                // check the total timer first so the leds go off as soon as time is up
                if (hold_count >= HOLD_CYCLES-1) begin
                    // the game controller can now wait for a serve or show game over
                    active <= 0; goal_done <= 1; leds <= 0;
                end else begin
                    hold_count <= hold_count + 1'b1;
                    if (flash_count >= FLASH_CYCLES-1) begin
                        // restart the flash timer and flip the pattern bit
                        flash_count <= 0; phase <= ~phase;
                    end else flash_count <= flash_count + 1'b1;
                    // the leds use the current phase, so a flip shows up on the next clock
                    leds <= phase ? 10'b0101010101 : 10'b1010101010;
                end
            // keep all leds off while waiting for another goal
            end else leds <= 10'd0;
        end
    end
endmodule
