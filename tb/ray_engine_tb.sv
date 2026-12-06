
`timescale 1ns / 1ps

module tb_ray_engine;
    logic clk = 0;
    logic rst = 1;
    logic start = 0, ignore_walls = 0;
    logic wall, done, last_side;
    logic [10:0] player_x, player_y;
    logic signed [10:0] ray_x, ray_y;
    logic [2:0] map_x, map_y;
    logic [19:0] wallDist;

    always #5 clk = ~clk;

    ray_engine uut (
        .clk(clk), .rst(rst), .start(start), .wall(wall && !ignore_walls),
        .player_x(player_x), .player_y(player_y), .ray_x(ray_x), .ray_y(ray_y),
        .map_x(map_x), .map_y(map_y), .done(done), .last_side(last_side), .wallDist(wallDist)
    );
    map_rom map (.map_x(map_x), .map_y(map_y), .wall(wall));

    task automatic launch(
        input logic [10:0] x, y,
        input logic signed [10:0] dx, dy
    );
        @(negedge clk);
        player_x = x;
        player_y = y;
        ray_x = dx;
        ray_y = dy;
        start = 1;
        @(negedge clk);
        start = 0;
    endtask

    task automatic expect_result(
        input logic [2:0] x, y,
        input logic axis,
        input logic [19:0] distance
    );
        wait (done);
        #1;
        if ({map_x, map_y, last_side, wallDist} !== {x, y, axis, distance})
            $fatal(1, "Hit (%0d,%0d) axis=%b distance=%0d, expected (%0d,%0d) axis=%b distance=%0d",
                   map_x, map_y, last_side, wallDist, x, y, axis, distance);
        @(posedge clk);
        #1;
        if (done !== 0)
            $fatal(1, "done must pulse for one cycle");
    endtask

    initial begin
        repeat (2) @(negedge clk);
        rst = 0;

        launch(11'd384, 11'd864, 11'sd256, -11'sd128);
        expect_result(2, 2, 1, 192);
        launch(11'd1664, 11'd896, 11'sd256, 0);
        expect_result(7, 3, 0, 128);
        launch(11'd384, 11'd896, -11'sd256, 0);
        expect_result(0, 3, 0, 128);
        launch(11'd640, 11'd896, 0, -11'sd256);
        expect_result(2, 2, 1, 128);
        launch(11'd384, 11'd1664, 0, 11'sd256);
        expect_result(1, 7, 1, 128);
        launch(11'd640, 11'd768, 0, -11'sd256);
        expect_result(2, 2, 1, 1);
        launch(11'd384, 11'd896, 0, 0);
        expect_result(1, 3, 1, 0);
        $display("PASS: geometric hits, both signs, zero axes, zero-distance clamp and repeated starts");

        ignore_walls = 1;
        launch(11'd384, 11'd896, 11'sd256, 0);
        expect_result(7, 3, 0, 0);
        launch(11'd384, 11'd896, 0, -11'sd256);
        expect_result(1, 0, 1, 0);
        ignore_walls = 0;

        launch(11'd1664, 11'd896, 11'sd256, 0);
        wait (uut.div_busy);
        @(negedge clk);
        rst = 1;
        #1;
        if ({map_x, map_y, last_side, wallDist, done} !== 28'd0 || uut.state !== uut.WAIT)
            $fatal(1, "Reset must abort active ray and clear result");
        @(negedge clk);
        rst = 0;
        launch(11'd1664, 11'd896, 11'sd256, 0);
        expect_result(7, 3, 0, 128);
        $display("PASS: boundaries, reset during division and restart");
        $finish;
    end

    initial begin
        #20000;
        $fatal(1, "Ray simulation timeout");
    end
endmodule

module tb_ray_engine_step_limit;
    logic clk = 0, rst = 1, start = 0, wall = 0;
    logic done;
    logic [2:0] map_x, map_y;
    logic [19:0] wallDist;
    always #5 clk = ~clk;

    ray_engine #(.MAX_STEPS(4'd2)) uut (
        .clk(clk), .rst(rst), .start(start), .wall(wall),
        .player_x(11'd384), .player_y(11'd896), .ray_x(11'sd256), .ray_y(11'sd0),
        .map_x(map_x), .map_y(map_y), .done(done), .last_side(), .wallDist(wallDist)
    );
    initial begin
        repeat (2) @(negedge clk);
        rst = 0;
        start = 1;
        @(negedge clk);
        start = 0;
        wait (done);
        #1;
        if (map_x !== 3'd3 || wallDist !== 0)
            $fatal(1, "Expected no hit at the step limit");

        @(posedge clk);
        @(negedge clk);
        start = 1;
        @(negedge clk);
        start = 0;
        wait (map_x == 3'd2);
        wait (map_x == 3'd3);
        @(negedge clk);
        wall = 1;
        wait (done);
        #1;
        if (map_x !== 3'd3 || wallDist !== 20'd384)
            $fatal(1, "Expected a hit on the final allowed step");
        $display("PASS: search limit and final-step hit priority");
        $finish;
    end
    initial begin
        #5000;
        $fatal(1, "Step-limit simulation timeout");
    end
endmodule
