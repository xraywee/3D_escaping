
module debug_minimap (
    input logic clk, rst, blank_start, switch_on,
    input logic [9:0] x, y,
    input logic [10:0] player_x, player_y,
    input logic signed [10:0] forward_x, forward_y,
    output logic visible,
    output logic [11:0] color
);
    (* ASYNC_REG = "TRUE" *) logic [1:0] switch_sync;
    logic enabled, wall;
    logic [5:0] marker_x, marker_y;
    logic signed [2:0] heading_x, heading_y;
    logic signed [6:0] dx, dy;

    function automatic logic signed [2:0] arrow_axis(input logic signed [10:0] axis);
        if (axis > 11'sd98) return 3'sd1;
        if (axis < -11'sd98) return -3'sd1;
        return 3'sd0;
    endfunction

    map_rom map (.map_x(x[5:3]), .map_y(y[5:3]), .wall(wall), .material());
    assign visible = enabled && x < 10'd64 && y < 10'd64;
    assign dx = $signed({1'b0, x[5:0]}) - $signed({1'b0, marker_x});
    assign dy = $signed({1'b0, y[5:0]}) - $signed({1'b0, marker_y});

    always @(*) begin
        if (dx >= -7'sd1 && dx <= 7'sd1 && dy >= -7'sd1 && dy <= 7'sd1)
            color = 12'h2F5;
        else if ((dx == (7'(heading_x) <<< 1) && dy == (7'(heading_y) <<< 1)) ||
                 (dx == 7'(heading_x) * 7'sd3 && dy == 7'(heading_y) * 7'sd3))
            color = 12'hFF2;
        else if (x[2:0] == 0 || y[2:0] == 0)
            color = 12'h111;
        else
            color = wall ? 12'hBBC : 12'h334;
    end

    always @(posedge clk) begin
        if (rst) begin
            switch_sync <= 0;
            enabled <= 0;
            marker_x <= 0;
            marker_y <= 0;
            heading_x <= 0;
            heading_y <= 0;
        end
        else begin
            switch_sync <= {switch_sync[0], switch_on};
            if (blank_start) begin
                enabled <= switch_sync[1];
                marker_x <= player_x[10:5];
                marker_y <= player_y[10:5];
                heading_x <= arrow_axis(forward_x);
                heading_y <= arrow_axis(forward_y);
            end
        end
    end
endmodule
