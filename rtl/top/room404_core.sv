module room404_core #(
    parameter integer DEBOUNCE_CYCLES = 503750,
    parameter integer MOVE_CYCLES = 6296875
) (
    input logic clk, rst,
    input logic sw1,
    input logic btnU, btnD, btnL, btnR,
    output logic [11:0] rgb,
    output logic Hsync, Vsync
);
    logic [10:0] player_x, player_y;
    logic signed [10:0] forward_x, forward_y;
    logic [9:0] x, y;
    logic pixel_tick, active, hsync, vsync, blank_start;
    logic ready, swapped, write_column, last_side;
    logic [6:0] column;
    logic [7:0] half_height;
    logic [11:0] column_data;
    logic [1:0] material;
    logic seam, minimap_visible;
    logic [11:0] minimap_color;

    player_controller #(
        .DEBOUNCE_CYCLES(DEBOUNCE_CYCLES), .MOVE_CYCLES(MOVE_CYCLES)
    ) player (
        .clk(clk), .rst(rst), .btnU(btnU), .btnD(btnD), .btnL(btnL), .btnR(btnR),
        .player_x(player_x), .player_y(player_y), .forward_x(forward_x), .forward_y(forward_y)
    );
    ray_controller rays (
        .clk(clk), .rst(rst), .player_x(player_x), .player_y(player_y),
        .forward_x(forward_x), .forward_y(forward_y), .swapped(swapped),
        .frame_ready(ready), .write_column(write_column), .column(column),
        .half_height(half_height), .last_side(last_side), .material(material), .seam(seam)
    );
    column_buffer columns (
        .clk(clk), .rst(rst), .blank_start(blank_start), .ready(ready),
        .write_column(write_column), .write_address(column), .write_data({material, seam, last_side, half_height}),
        .read_address(x[9:3]), .read_data(column_data), .swapped(swapped)
    );
    vga_controller video (
        .clk(clk), .rst(rst), .pixel_tick(pixel_tick), .x(x), .y(y),
        .active(active), .hsync(hsync), .vsync(vsync), .blank_start(blank_start)
    );
    debug_minimap minimap (
        .clk(clk), .rst(rst), .blank_start(blank_start), .switch_on(sw1),
        .x(x), .y(y), .player_x(player_x), .player_y(player_y),
        .forward_x(forward_x), .forward_y(forward_y),
        .visible(minimap_visible), .color(minimap_color)
    );
    vga_renderer renderer (
        .clk(clk), .rst(rst), .pixel_tick(pixel_tick), .y(y), .active(active),
        .hsync(hsync), .vsync(vsync), .column_data(column_data), .rgb(rgb),
        .minimap_visible(minimap_visible), .minimap_color(minimap_color),
        .Hsync(Hsync), .Vsync(Vsync)
    );
endmodule
