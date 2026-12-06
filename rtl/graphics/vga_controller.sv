module vga_controller (
    input logic clk, rst,
    output logic pixel_tick,
    output logic [9:0] x, y,
    output logic active, hsync, vsync, blank_start
);
    // Visible region, front porch, sync pulse, and back porch.
    localparam logic [9:0] H_VISIBLE = 10'd640, H_FRONT = 10'd16,
                           H_SYNC = 10'd96, H_BACK = 10'd48;
    localparam logic [9:0] V_VISIBLE = 10'd480, V_FRONT = 10'd10,
                           V_SYNC = 10'd2, V_BACK = 10'd33;
    localparam logic [9:0] H_TOTAL = H_VISIBLE + H_FRONT + H_SYNC + H_BACK;
    localparam logic [9:0] V_TOTAL = V_VISIBLE + V_FRONT + V_SYNC + V_BACK;
    localparam logic [9:0] H_SYNC_START = H_VISIBLE + H_FRONT;
    localparam logic [9:0] V_SYNC_START = V_VISIBLE + V_FRONT;

    logic [1:0] phase;

    assign pixel_tick = (phase == 2'd3);
    assign active = (x < H_VISIBLE) && (y < V_VISIBLE);
    assign hsync = !(x >= H_SYNC_START && x < H_SYNC_START + H_SYNC);
    assign vsync = !(y >= V_SYNC_START && y < V_SYNC_START + V_SYNC);
    assign blank_start = pixel_tick && (x == (H_TOTAL - 10'd1)) && (y == (V_VISIBLE - 10'd1));

    always_ff @(posedge clk) begin
        if (rst) begin
            phase <= 0;
            x <= 0;
            y <= 0;
        end
        else begin
            phase <= phase + 1'b1;
            if (pixel_tick) begin
                if (x == (H_TOTAL - 10'd1)) begin
                    x <= 0;
                    if (y == (V_TOTAL - 10'd1))
                        y <= 0;
                    else
                        y <= y + 1'b1;
                end
                else
                    x <= x + 1'b1;
            end
        end
    end
endmodule
