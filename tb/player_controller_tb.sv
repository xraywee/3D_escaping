`timescale 1ns / 1ps

module tb_player_controller;
    logic clk = 0, rst = 1;
    logic btnU = 0, btnD = 0, btnL = 0, btnR = 0;
    logic [10:0] player_x, player_y;
    logic signed [10:0] forward_x, forward_y;
    logic [10:0] stop_x, stop_y;

    always #5 clk = ~clk;
    player_controller #(.DEBOUNCE_CYCLES(5), .MOVE_CYCLES(20)) uut (.*);

    function automatic bit blocked(input integer x, y);
        if (x < 0 || x >= 2048 || y < 0 || y >= 2048)
            return 1;
        x = x / 256;
        y = y / 256;
        return x == 0 || x == 7 || y == 0 || y == 7 ||
               (y == 2 && (x == 2 || x == 3)) ||
               (y == 4 && (x == 4 || x == 5));
    endfunction

    always @(negedge clk) begin
        if (!rst)
            for (integer dx = -32; dx <= 32; dx += 64)
                for (integer dy = -32; dy <= 32; dy += 64)
                    if (blocked(int'(player_x) + dx, int'(player_y) + dy))
                        $fatal(1, "Footprint entered a wall or crossed map bounds");
    end

    initial begin
        repeat (3) @(negedge clk);
        rst = 0;
        btnU = 1;
        repeat (3) @(negedge clk);
        btnU = 0;
        repeat (22) @(negedge clk);
        if (player_x !== 11'd640)
            $fatal(1, "Bounce caused a movement");

        btnU = 1;
        repeat (85) @(negedge clk);
        if (player_x <= 11'd672 || player_y != 11'd896)
            $fatal(1, "Held forward did not repeat");
        repeat (900) @(negedge clk);
        stop_x = player_x;
        if (stop_x < 11'd1728 || stop_x + 11'd32 >= 11'd1792)
            $fatal(1, "Forward collision did not stop the player footprint");
        repeat (100) @(negedge clk);
        if (player_x !== stop_x || player_y !== 11'd896)
            $fatal(1, "Held forward moved through the wall");

        btnU = 0;
        btnD = 1;
        repeat (85) @(negedge clk);
        if (player_x >= stop_x - 11'd32)
            $fatal(1, "Held backward did not repeat");
        btnD = 0;
        btnL = 1;
        repeat (85) @(negedge clk);
        if (forward_y >= -11'sd50)
            $fatal(1, "Held left did not keep turning");
        btnL = 0;
        btnR = 1;
        repeat (165) @(negedge clk);
        if (forward_y <= 11'sd50)
            $fatal(1, "Held right did not keep turning");
        btnR = 0;
        btnU = 1;
        repeat (1200) @(negedge clk);
        stop_y = player_y;
        if (stop_y <= 11'd1024 || stop_y + 11'd32 >= 11'd1792)
            $fatal(1, "Diagonal move did not stay inside the map");
        repeat (100) @(negedge clk);
        if (player_y !== stop_y)
            $fatal(1, "Player slipped through the south wall");
        rst = 1;
        btnU = 0;
        repeat (3) @(negedge clk);
        rst = 0;
        btnD = 1;
        repeat (700) @(negedge clk);
        if (player_x !== 11'd288 || player_y !== 11'd896)
            $fatal(1, "Perpendicular west-facing collision drifted or wrapped");

        btnD = 0;
        btnR = 1;
        repeat (85) @(negedge clk);
        btnR = 0;
        btnD = 1;
        repeat (220) @(negedge clk);
        if (player_x !== 11'd288 || player_y >= 11'd896)
            $fatal(1, "Oblique wall contact must retain only its tangent component");
        $display("PASS: perpendicular stop, oblique sliding and footprint bounds");
        $display("PASS: button bounce, held forward/back/left/right, wall collision and diagonal motion");
        $finish;
    end
endmodule
