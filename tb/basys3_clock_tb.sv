`timescale 1ns/1ps
module tb_board_smoke;
    logic clk100 = 0, sw0 = 1;
    logic Hsync, Vsync;
    realtime left_edge, sync_width;
    always #5 clk100 = ~clk100;

    room404_top uut (
        .clk100(clk100), .sw0(sw0), .sw1(1'b0),
        .btnU(1'b0), .btnD(1'b0), .btnL(1'b0), .btnR(1'b0),
        .vgaRed(), .vgaGreen(), .vgaBlue(), .Hsync(Hsync), .Vsync(Vsync)
    );

    initial begin
        wait (uut.locked);
        #100;
        if (uut.reset_sync[1] !== 1'b1 || uut.core.x !== 0)
            $fatal(1, "Reset switch must hold VGA at origin");

        sw0 = 0;
        @(negedge Hsync);
        left_edge = $realtime;
        @(posedge Hsync);
        sync_width = $realtime - left_edge;
        if (sync_width < 3809 || sync_width > 3815)
            $fatal(1, "Board hsync width is %0.3f ns", sync_width);

        sw0 = 1;
        #100;
        if (uut.core.x !== 0 || uut.core.y !== 0)
            $fatal(1, "Reset switch must restart scan counters");
        $display("PASS: board clock lock, SW0 reset and %0.3f ns Hsync", sync_width);
        $finish;
    end

    initial begin
        #1000000;
        $fatal(1, "Board smoke test timeout");
    end
endmodule
