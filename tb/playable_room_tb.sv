`timescale 1ns / 1ps

module tb_playable_room;
    logic clk = 0, rst = 1;
    logic btnU = 0, btnD = 0, btnL = 0, btnR = 0;
    logic [11:0] rgb;
    logic sw1 = 0;
    logic Hsync, Vsync;
    integer writes = 0, swaps = 0;
    integer active_pixels = 0, hsync_pixels = 0, vsync_pixels = 0;
    integer first_height, different_heights = 0;
    logic [11:0] expected_columns [0:1][0:79];
    logic [11:0] displayed_column;
    logic [11:0] expected_rgb;
    integer x, y, height, joints = 0, accents = 0;
    integer expected_x = 0, expected_y = 0, clocks_since_pixel = 0;

    always #5 clk = ~clk;

    room404_core #(.DEBOUNCE_CYCLES(4), .MOVE_CYCLES(1000)) uut (.*);

    function automatic bit map_wall(input integer mx, my);
        logic [7:0] row;
        case (my)
            1, 3, 5, 6: row = 8'b10000001;
            2: row = 8'b10110001;
            4: row = 8'b10001101;
            default: row = 8'b11111111;
        endcase
        return row[7 - mx];
    endfunction

    // Compare boundary times against the starting position for each visited cell.
    function automatic logic [11:0] model_column(
        input integer px, py, fx, fy, column
    );
        integer mx, my, dx, dy, camera, sx, sy, ax, ay, bx, by, depth, hh;
        integer u, material;
        bit y_side, joint;
        camera = ((column * 2 - 79) * 17) / 8;
        dx = fx - ((fy * camera) >>> 8);
        dy = fy + ((fx * camera) >>> 8);
        mx = px / 256;
        my = py / 256;
        sx = dx < 0 ? -1 : 1;
        sy = dy < 0 ? -1 : 1;
        ax = dx < 0 ? -dx : dx;
        ay = dy < 0 ? -dy : dy;
        for (integer step = 0; step < 14; step = step + 1) begin
            bx = sx > 0 ? (mx + 1) * 256 - px : px - mx * 256;
            by = sy > 0 ? (my + 1) * 256 - py : py - my * 256;
            y_side = ax == 0 || (ay != 0 && bx * ay >= by * ax);
            if (y_side)
                my = my + sy;
            else
                mx = mx + sx;
            if (mx < 0 || mx > 7 || my < 0 || my > 7)
                return 0;
            if (map_wall(mx, my)) begin
                depth = y_side ? (by * 256) / ay : (bx * 256) / ax;
                hh = (depth == 0) ? 240 : 61440 / depth;
                if (hh > 240) hh = 240;
                if (hh == 0) hh = 1;
                if (depth == 0) depth = 1;
                u = (y_side ? px + ((depth * dx) >>> 8) :
                              py + ((depth * dy) >>> 8)) & 255;
                joint = u < 12 || u >= 244;
                material = 0;
                if (mx == 7 && (my == 3 || my == 4)) material = 1;
                if (my == 2 && (mx == 2 || mx == 3)) material = 2;
                return {2'(material), joint, y_side, 8'(hh)};
            end
        end
        return 0;
    endfunction

    always @(posedge clk) begin
        if (!rst) begin
            clocks_since_pixel = clocks_since_pixel + 1;
            if (uut.write_column) begin
                if (uut.column !== 7'(writes) || uut.swapped)
                    $fatal(1, "Column write sequence or read/write ownership violated");
                if ({uut.material, uut.seam, uut.last_side, uut.half_height} !== model_column(
                    int'(uut.rays.origin_x), int'(uut.rays.origin_y),
                    int'($signed(uut.rays.view_x)), int'($signed(uut.rays.view_y)), writes))
                    $fatal(1, "Ray or projected height differs from reference at column %0d", writes);
                expected_columns[swaps % 2][writes] = {uut.material, uut.seam, uut.last_side, uut.half_height};
                if (writes == 0) first_height = int'(uut.half_height);
                else if (int'(uut.half_height) != first_height) different_heights = 1;
                if (uut.seam) joints++;
                if (uut.material != 0) accents++;
                writes = writes + 1;
            end

            if (uut.pixel_tick) begin
                x = uut.x;
                y = uut.y;
                if (x != expected_x || y != expected_y || clocks_since_pixel != 4)
                    $fatal(1, "Wrong scan position or pixel interval");
                clocks_since_pixel = 0;
                if (expected_x == 799) begin
                    expected_x = 0;
                    expected_y = expected_y == 524 ? 0 : expected_y + 1;
                end
                else
                    expected_x = expected_x + 1;
                if (x < 640 && y < 480) active_pixels = active_pixels + 1;
                if (x >= 656 && x < 752) hsync_pixels = hsync_pixels + 1;
                if (y >= 490 && y < 492) vsync_pixels = vsync_pixels + 1;
                displayed_column = 0;
                if (swaps != 0 && x < 640)
                    displayed_column = expected_columns[(swaps - 1) % 2][x / 8];
                height = int'(displayed_column[7:0]);
                if (x >= 640 || y >= 480)
                    expected_rgb = 12'h000;
                else if (y >= 240 - height && y < 240 + height) begin
                    case (displayed_column[11:10])
                        1: expected_rgb = displayed_column[8] ? 12'h157 : 12'h2CD;
                        2: expected_rgb = displayed_column[8] ? 12'h851 : 12'hFB3;
                        default: expected_rgb = displayed_column[8] ? 12'h754 : 12'hDAB;
                    endcase
                    if (displayed_column[9]) expected_rgb = (expected_rgb >> 1) & 12'h777;
                end
                else
                    expected_rgb = y < 240 ? 12'h48A : 12'h343;
                if (swaps == 1 && x < 64 && y < 64) begin
                    if (x == 1 && y == 1 && uut.minimap_color !== 12'hBBC)
                        $fatal(1, "Expected a wall in the minimap corner");
                    expected_rgb = uut.minimap_color;
                end
                if (uut.swapped) begin
                    if (writes != 80 || x != 799 || y != 479)
                        $fatal(1, "Buffer switched before all 80 columns or outside vertical blank");
                    swaps = swaps + 1;
                    writes = 0;
                end
                #1;
                if (rgb !== expected_rgb ||
                    Hsync !== !(x >= 656 && x < 752) ||
                    Vsync !== !(y >= 490 && y < 492))
                    $fatal(1, "Wrong VGA pixel or sync at (%0d,%0d)", x, y);
                if (x == 799 && y == 524) begin
                    if (active_pixels != 307200 || hsync_pixels != 50400 || vsync_pixels != 1600)
                        $fatal(1, "Incorrect VGA frame timing");
                    active_pixels = 0;
                    hsync_pixels = 0;
                    vsync_pixels = 0;
                end
            end
        end
    end

    initial begin
        repeat (3) @(negedge clk);
        rst = 0;
        wait (uut.ready);
        @(negedge clk);
        sw1 = 1;
        btnU = 1;
        btnR = 1;
        repeat (3000) @(negedge clk);
        btnU = 0;
        btnR = 0;
        wait (swaps == 1);
        @(negedge clk);
        sw1 = 0;
        wait (swaps == 2);
        @(negedge clk);
        if (uut.player_x == 11'd640 || uut.forward_y == 0 ||
            uut.rays.origin_x == 11'd640 || uut.rays.view_y == 0 ||
            !different_heights)
            $fatal(1, "Movement and turning failed to produce a new perspective");
        // Complete the visible area after the second swap.
        wait (swaps == 3);
        @(negedge clk);
        if (joints == 0 || accents == 0) $fatal(1, "Expected seams and color markers");
        $display("PASS: independent model matched three 80-column renders and VGA used coherent frames");
        $finish;
    end

    initial begin
        #60000000;
        $fatal(1, "Room simulation timeout");
    end
endmodule
