
`timescale 1ns / 1ps
module tb_debug_minimap;
    logic clk = 0, rst = 1, blank_start = 0, switch_on = 0;
    logic [9:0] x, y;
    logic [10:0] player_x = 640, player_y = 896;
    logic signed [10:0] forward_x = 256, forward_y = 0;
    logic visible;
    logic [11:0] color;

    always #5 clk = ~clk;
    debug_minimap uut (.*);

    task automatic sample(input logic [9:0] px, py, input logic view_on,
                          input logic [11:0] expected);
        x = px;
        y = py;
        #1;
        if (visible !== view_on || (view_on && color !== expected))
            $fatal(1, "Wrong minimap result at (%0d,%0d): %b %h", px, py, visible, color);
    endtask

    task automatic frame_edge;
        @(negedge clk);
        blank_start = 1;
        @(negedge clk);
        blank_start = 0;
    endtask

    initial begin
        repeat (2) @(negedge clk);
        rst = 0;
        switch_on = 1;
        repeat (4) @(negedge clk);
        sample(1, 1, 0, 0);
        frame_edge();
        sample(1, 1, 1, 12'hBBC);
        sample(9, 9, 1, 12'h334);
        sample(20, 28, 1, 12'h2F5);
        sample(23, 28, 1, 12'hFF2);
        sample(64, 28, 0, 0);

        player_x = 704;
        forward_x = 0;
        forward_y = -256;
        sample(23, 28, 1, 12'hFF2);
        frame_edge();
        sample(22, 28, 1, 12'h2F5);
        sample(22, 25, 1, 12'hFF2);
        switch_on = 0;
        repeat (4) @(negedge clk);
        sample(22, 25, 1, 12'hFF2);
        frame_edge();
        sample(22, 25, 0, 0);
        $display("PASS: minimap walls, floor, subcell position, heading and frame-latched toggle");
        $finish;
    end
endmodule
