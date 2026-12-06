module ray_controller (
    input logic clk, rst,
    input logic [10:0] player_x, player_y,
    input logic signed [10:0] forward_x, forward_y,
    input logic swapped,
    output logic frame_ready, write_column,
    output logic [6:0] column,
    output logic [7:0] half_height,
    output logic last_side,
    output logic [1:0] material,
    output logic seam
);
    typedef enum logic [2:0] { SNAPSHOT, PREPARE, PLANE, AIM, CAST, TRACE, PROJECT, READY } state_t;
    state_t state;
    logic [10:0] origin_x, origin_y;
    logic signed [10:0] view_x, view_y, ray_x, ray_y;
    logic signed [8:0] centered_column, camera_x;
    logic signed [19:0] offset_x, offset_y;
    logic [2:0] map_x, map_y;
    logic wall, ray_done, height_done;
    logic [19:0] wallDist;
    logic signed [31:0] tangent_product;
    logic [7:0] tangent_origin, hit_fraction;

    // The tangent axis is Y for an X-side hit, and X for a Y-side hit.
    assign hit_fraction = tangent_origin + tangent_product[15:8];
    assign seam = (hit_fraction < 8'd12 || hit_fraction >= 8'd244);

    // Sample pixel-column centers across the camera plane (about 67 degrees).
    // The perpendicular plane keeps DDA's ray parameter in camera-depth units.
    assign centered_column = $signed({1'b0, column, 1'b0}) - 9'sd79;

    map_rom map (.map_x(map_x), .map_y(map_y), .wall(wall), .material(material));
    ray_engine engine (
        .clk(clk), .rst(rst), .start(state == CAST), .wall(wall),
        .player_x(origin_x), .player_y(origin_y), .ray_x(ray_x), .ray_y(ray_y),
        .map_x(map_x), .map_y(map_y), .done(ray_done), .last_side(last_side), .wallDist(wallDist)
    );
    height_calculator height (
        .clk(clk), .rst(rst), .start(state == TRACE && ray_done),
        .wallDist(wallDist), .done(height_done), .half_height(half_height)
    );

    assign write_column = (state == PROJECT) && height_done;
    assign frame_ready = (state == READY);

    always @(posedge clk) begin
        if (rst) begin
            state <= SNAPSHOT;
            column <= 0;
            origin_x <= 0;
            origin_y <= 0;
            view_x <= 0;
            view_y <= 0;
            ray_x <= 0;
            ray_y <= 0;
            camera_x <= 0;
            offset_x <= 0;
            offset_y <= 0;
            tangent_product <= 0;
            tangent_origin <= 0;
        end
        else begin
            case (state)
                SNAPSHOT: begin
                    origin_x <= player_x;
                    origin_y <= player_y;
                    view_x <= forward_x;
                    view_y <= forward_y;
                    column <= 0;
                    state <= PREPARE;
                end
                PREPARE: begin
                    camera_x <= 9'(($signed(centered_column) * 16'sd17) / 16'sd8);
                    state <= PLANE;
                end
                PLANE: begin
                    offset_x <= view_y * camera_x;
                    offset_y <= view_x * camera_x;
                    state <= AIM;
                end
                AIM: begin
                    ray_x <= view_x - $signed(offset_x[18:8]);
                    ray_y <= view_y + $signed(offset_y[18:8]);
                    state <= CAST;
                end
                CAST: state <= TRACE;
                TRACE: if (ray_done) begin
                    tangent_product <= $signed({1'b0, wallDist}) * (last_side ? ray_x : ray_y);
                    tangent_origin <= last_side ? origin_x[7:0] : origin_y[7:0];
                    state <= PROJECT;
                end
                PROJECT: if (height_done) begin
                    if (column == 7'd79)
                        state <= READY;
                    else begin
                        column <= column + 1'b1;
                        state <= PREPARE;
                    end
                end
                READY: if (swapped) state <= SNAPSHOT;
                default: state <= SNAPSHOT;
            endcase
        end
    end
endmodule
