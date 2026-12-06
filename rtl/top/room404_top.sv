module room404_top (
    input logic clk100, sw0, sw1,
    input logic btnU, btnD, btnL, btnR,
    output logic [3:0] vgaRed, vgaGreen, vgaBlue,
    output logic Hsync, Vsync
);
    logic feedback, feedback_buffered, video_clock_raw, video_clock, locked;
    logic reset_request;
    (* ASYNC_REG = "TRUE" *) logic [1:0] reset_sync = 2'b11;

    // 100 MHz / 5 * 50.375 / 10 = 100.75 MHz. VGA advances every fourth cycle.
    MMCME2_BASE #(
        .CLKIN1_PERIOD(10.0), .DIVCLK_DIVIDE(5), .CLKFBOUT_MULT_F(50.375),
        .CLKOUT0_DIVIDE_F(10.0), .STARTUP_WAIT("FALSE")
    ) clock_manager (
        .CLKIN1(clk100), .CLKFBIN(feedback_buffered), .CLKFBOUT(feedback),
        .CLKOUT0(video_clock_raw), .LOCKED(locked), .PWRDWN(1'b0), .RST(1'b0)
    );
    BUFG feedback_buf (.I(feedback), .O(feedback_buffered));
    BUFG video_buf (.I(video_clock_raw), .O(video_clock));

    assign reset_request = sw0 || !locked;
    always @(posedge video_clock or posedge reset_request) begin
        if (reset_request)
            reset_sync <= 2'b11;
        else
            reset_sync <= {reset_sync[0], 1'b0};
    end

    room404_core core (
        .clk(video_clock), .rst(reset_sync[1]), .sw1(sw1),
        .btnU(btnU), .btnD(btnD), .btnL(btnL), .btnR(btnR),
        .rgb({vgaRed, vgaGreen, vgaBlue}), .Hsync(Hsync), .Vsync(Vsync)
    );
endmodule
