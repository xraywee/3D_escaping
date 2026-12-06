
module map_rom (
    input  logic [2:0] map_x,
    input  logic [2:0] map_y,
    output logic wall,
    output logic [1:0] material
);

    logic [7:0] row_data;

    assign material = (map_x == 3'd7 && (map_y == 3'd3 || map_y == 3'd4)) ? 2'd1 :
                      (map_y == 3'd2 && (map_x == 3'd2 || map_x == 3'd3)) ? 2'd2 : 2'd0;

    always_comb begin
        case (map_y)
            3'd0: row_data = 8'b11111111;
            3'd1: row_data = 8'b10000001;
            3'd2: row_data = 8'b10110001;
            3'd3: row_data = 8'b10000001;
            3'd4: row_data = 8'b10001101;
            3'd5: row_data = 8'b10000001;
            3'd6: row_data = 8'b10000001;
            3'd7: row_data = 8'b11111111;
            default: row_data = 8'b11111111;
        endcase

        wall = row_data[7 - map_x];
    end

endmodule
