module vga_renderer (
    input logic clk, rst, pixel_tick,
    input logic [9:0] y,
    input logic active, hsync, vsync,
    input logic [11:0] column_data,
    input logic minimap_visible,
    input logic [11:0] minimap_color,
    output logic [11:0] rgb,
    output logic Hsync, Vsync
);
    logic [9:0] half_height;
    logic [11:0] wall_color, joint_color, pixel_color;

    always_comb begin
        case (column_data[11:10])
            2'd1: wall_color = column_data[8] ? 12'h157 : 12'h2CD;
            2'd2: wall_color = column_data[8] ? 12'h851 : 12'hFB3;
            default: wall_color = column_data[8] ? 12'h754 : 12'hDAB;
        endcase
    end
    assign joint_color = {1'b0, wall_color[11:9], 1'b0, wall_color[7:5], 1'b0, wall_color[3:1]};
    assign half_height = {2'b00, column_data[7:0]};

    // Select the pixel first, then latch RGB and sync on the same pixel tick.
    always_comb begin
        if (!active)
            pixel_color = 12'h000;
        else if (minimap_visible)
            pixel_color = minimap_color;
        else if (y >= 10'd240 - half_height && y < 10'd240 + half_height)
            pixel_color = column_data[9] ? joint_color : wall_color;
        else if (y < 10'd240)
            pixel_color = 12'h48A;
        else
            pixel_color = 12'h343;
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            rgb <= 0;
            Hsync <= 1;
            Vsync <= 1;
        end
        else if (pixel_tick) begin
            rgb <= pixel_color;
            Hsync <= hsync;
            Vsync <= vsync;
        end
    end
endmodule
