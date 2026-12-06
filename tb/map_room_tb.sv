
`timescale 1ns / 1ps

module tb_map_rom;

    logic [2:0] map_x;
    logic [2:0] map_y;
    logic wall;

    map_rom dut (
        .map_x(map_x),
        .map_y(map_y),
        .wall(wall)
    );

    initial begin
        map_x = 0;
        map_y = 3;
        #10;
        $display("wall = %b", wall);

        map_x = 1;
        map_y = 3;
        #10;
        $display("wall = %b", wall);

        map_x = 2;
        map_y = 2;
        #10;
        $display("wall = %b", wall);

        $finish;
    end

endmodule
