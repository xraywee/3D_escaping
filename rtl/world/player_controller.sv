module player_controller #(
    parameter integer DEBOUNCE_CYCLES = 503750,
    parameter integer MOVE_CYCLES = 6296875
) (
    input logic clk, rst,
    input logic btnU, btnD, btnL, btnR,
    output logic [10:0] player_x, player_y,
    output logic signed [10:0] forward_x, forward_y
);
    localparam integer COUNT_WIDTH = (MOVE_CYCLES < 2) ? 1 : $clog2(MOVE_CYCLES);
    localparam logic signed [12:0] RADIUS = 13'sd32;
    logic [COUNT_WIDTH-1:0] tick_count;
    logic [3:0] raw_buttons, pressed;
    logic [4:0] heading;
    logic signed [10:0] step_x, step_y;
    logic signed [12:0] current_x, current_y, candidate_x, candidate_y, accepted_x;
    logic signed [12:0] pending_x, pending_y, resolved_x;
    logic check_x, check_y;
    logic signed [12:0] x_low, x_high, y_low, y_high;
    logic signed [12:0] accepted_low, accepted_high, next_low, next_high;
    logic [3:0] x_walls, y_walls;

    assign raw_buttons = {btnR, btnL, btnD, btnU};
    for (genvar i = 0; i < 4; i = i + 1) begin : buttons
        button_filter #(.STABLE_CYCLES(DEBOUNCE_CYCLES)) filter (
            .clk(clk), .rst(rst), .raw_button(raw_buttons[i]), .pressed(pressed[i])
        );
    end

    heading_lut view (.heading(heading), .x(forward_x), .y(forward_y));

    // Round toward zero symmetrically for opposite headings.
    // Resolve X and then Y so only an unblocked tangential component slides.
    assign step_x = (forward_x + (forward_x[10] ? 11'sd7 : 11'sd0)) >>> 3;
    assign step_y = (forward_y + (forward_y[10] ? 11'sd7 : 11'sd0)) >>> 3;
    assign current_x = $signed({2'b00, player_x});
    assign current_y = $signed({2'b00, player_y});
    assign candidate_x = pressed[0] ? current_x + 13'(step_x) : current_x - 13'(step_x);
    assign candidate_y = pressed[0] ? current_y + 13'(step_y) : current_y - 13'(step_y);
    assign x_low = pending_x - RADIUS;
    assign x_high = pending_x + RADIUS;
    assign y_low = current_y - RADIUS;
    assign y_high = current_y + RADIUS;
    assign accepted_x = (x_low < 0 || x_high >= 13'sd2048 || (|x_walls)) ?
                        current_x : pending_x;
    assign accepted_low = resolved_x - RADIUS;
    assign accepted_high = resolved_x + RADIUS;
    assign next_low = pending_y - RADIUS;
    assign next_high = pending_y + RADIUS;

    for (genvar i = 0; i < 4; i = i + 1) begin : corners
        map_rom x_cell (
            .map_x((i % 2) ? x_high[10:8] : x_low[10:8]),
            .map_y((i / 2) ? y_high[10:8] : y_low[10:8]),
            .wall(x_walls[i])
        );
        map_rom y_cell (
            .map_x((i % 2) ? accepted_high[10:8] : accepted_low[10:8]),
            .map_y((i / 2) ? next_high[10:8] : next_low[10:8]),
            .wall(y_walls[i])
        );
    end

    always @(posedge clk) begin
        if (rst) begin
            tick_count <= 0;
            heading <= 0;
            player_x <= 11'd640;
            player_y <= 11'd896;
            pending_x <= 0;
            pending_y <= 0;
            resolved_x <= 0;
            check_x <= 0;
            check_y <= 0;
        end
        else begin
            check_x <= 0;
            check_y <= check_x;
            if (tick_count == COUNT_WIDTH'(MOVE_CYCLES - 1)) begin
                tick_count <= 0;
                if (pressed[3] != pressed[2]) begin
                    if (pressed[3])
                        heading <= heading + 1'b1;
                    else
                        heading <= heading - 1'b1;
                end
                if (pressed[0] != pressed[1] && !check_x && !check_y) begin
                    pending_x <= candidate_x;
                    pending_y <= candidate_y;
                    check_x <= 1;
                end
            end
            else
                tick_count <= tick_count + 1'b1;

            // Register the X collision result before looking up Y's corners.
            if (check_x)
                resolved_x <= accepted_x;
            if (check_y) begin
                player_x <= resolved_x[10:0];
                if (next_low >= 0 && next_high < 13'sd2048 && !(|y_walls))
                    player_y <= pending_y[10:0];
            end
        end
    end
endmodule
