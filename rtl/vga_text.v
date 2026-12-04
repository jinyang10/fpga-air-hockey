// On-screen text messages drawn with a small pixel font.
module vga_text #(
    parameter integer START_X = 220,
    parameter integer START_Y = 210
)(
    input wire [9:0] x, input wire [9:0] y,
    input wire [2:0] message_id, output wire lit
);
    wire [9:0] rx = x - START_X;
    wire [9:0] ry = y - START_Y;
    wire [4:0] ch_index = rx / 10'd18;
    wire [3:0] char_x = (rx % 10'd18) / 10'd3;
    wire [2:0] char_y = ry / 10'd3;
    reg [7:0] c;
    reg [34:0] glyph;
    // Character at this position of the selected message
    always @(*) begin
        c = 8'h20;
        case (message_id)
            3'd1: begin
                case(ch_index)
                    0:c="A"; 1:c="I"; 2:c="R"; 3:c=" ";
                    4:c="H"; 5:c="O"; 6:c="C"; 7:c="K";
                    8:c="E"; 9:c="Y"; default:c=" ";
                endcase
            end
            3'd2: begin
                case(ch_index)
                    0:c="P"; 1:c="R"; 2:c="E"; 3:c="S";
                    4:c="S"; 5:c=" "; 6:c="S"; 7:c="T";
                    8:c="A"; 9:c="R"; 10:c="T"; default:c=" ";
                endcase
            end
            3'd3: begin
                case(ch_index)
                    0:c="P"; 1:c="R"; 2:c="E"; 3:c="S";
                    4:c="S"; 5:c=" "; 6:c="S"; 7:c="E";
                    8:c="R"; 9:c="V"; 10:c="E"; default:c=" ";
                endcase
            end
            3'd4: begin
                case(ch_index)
                    0:c="P"; 1:c="A"; 2:c="U"; 3:c="S";
                    4:c="E"; 5:c="D"; default:c=" ";
                endcase
            end
            3'd5: begin
                case(ch_index)
                    0:c="G"; 1:c="A"; 2:c="M"; 3:c="E";
                    4:c=" "; 5:c="O"; 6:c="V"; 7:c="E";
                    8:c="R"; default:c=" ";
                endcase
            end
            3'd6: begin
                case(ch_index)
                    0:c="Y"; 1:c="O"; 2:c="U"; 3:c=" ";
                    4:c="W"; 5:c="I"; 6:c="N"; default:c=" ";
                endcase
            end
            3'd7: begin
                case(ch_index)
                    0:c="C"; 1:c="P"; 2:c="U"; 3:c=" ";
                    4:c="W"; 5:c="I"; 6:c="N"; 7:c="S";
                    default:c=" ";
                endcase
            end
            default: c=" ";
        endcase
    end
    // Font bitmaps
    always @(*) begin
        case(c)
            "A": glyph = 35'b01110100011000111111100011000110001;
            "B": glyph = 35'b11110100011000111110100011000111110;
            "C": glyph = 35'b01111100001000010000100001000001111;
            "D": glyph = 35'b11110100011000110001100011000111110;
            "E": glyph = 35'b11111100001000011110100001000011111;
            "G": glyph = 35'b01111100001000010111100011000101111;
            "H": glyph = 35'b10001100011000111111100011000110001;
            "I": glyph = 35'b11111001000010000100001000010011111;
            "K": glyph = 35'b10001100101010011000101001001010001;
            "M": glyph = 35'b10001110111010110101100011000110001;
            "N": glyph = 35'b10001110011010110011100011000110001;
            "O": glyph = 35'b01110100011000110001100011000101110;
            "P": glyph = 35'b11110100011000111110100001000010000;
            "R": glyph = 35'b11110100011000111110101001001010001;
            "S": glyph = 35'b01111100001000001110000010000111110;
            "T": glyph = 35'b11111001000010000100001000010000100;
            "U": glyph = 35'b10001100011000110001100011000101110;
            "V": glyph = 35'b10001100011000110001100010101000100;
            "W": glyph = 35'b10001100011000110101101011010101010;
            "Y": glyph = 35'b10001100010101000100001000010000100;
            default: glyph = 35'd0;
        endcase
    end
    assign lit = (message_id != 0) && (x >= START_X) && (x < START_X+216) &&
                 (y >= START_Y) && (y < START_Y+21) &&
                 (ch_index < 12) && (char_x < 5) && (char_y < 7) &&
                 glyph[34 - (char_y*5) - char_x];
endmodule
