
module ray_engine #(
    parameter logic [3:0] MAX_STEPS = 4'd14
) (
    input  logic clk,
    input  logic rst,
    input  logic start,
    input  logic wall,

    input  logic [10:0] player_x, player_y,       // unsigned Q3.8
    input  logic signed [10:0] ray_x, ray_y,    // signed, 8 fractional bits

    output logic [2:0] map_x,
    output logic [2:0] map_y,
    output logic done,
    output logic last_side,  // 0 = X, 1 = Y
    output logic [19:0] wallDist  // 8 fractional bits, zero means no hit
);

    typedef enum logic [2:0] {
        WAIT,
        INIT,
        STEP,
        CHECK,
        DONE
    } state_t;

    state_t state, next_state;
    logic [10:0] input_abs_x, input_abs_y, abs_x, abs_y;
    logic [8:0] first_x, first_y;
    logic [11:0] next_x, next_y, crossed;
    logic [22:0] sideDistX, sideDistY;
    logic [18:0] deltaDistX, deltaDistY;
    logic step_x, step_y;
    logic step_on_x, step_outside, stop_step;
    logic [3:0] step_count;
    logic div_start, div_busy, div_done;
    logic [19:0] distance_quotient;

    assign input_abs_x = ray_x[10] ? -$unsigned(ray_x) : $unsigned(ray_x);
    assign input_abs_y = ray_y[10] ? -$unsigned(ray_y) : $unsigned(ray_y);
    assign first_x = ray_x[10] ? {1'b0, player_x[7:0]} :
                                9'd256 - {1'b0, player_x[7:0]};
    assign first_y = ray_y[10] ? {1'b0, player_y[7:0]} :
                                9'd256 - {1'b0, player_y[7:0]};

    // Compare crossing times by multiplying both by |ray_x * ray_y|.
    assign step_on_x = (abs_y == 0) || ((abs_x != 0) && (sideDistX < sideDistY));
    assign step_outside = step_on_x ?
                          (map_x == (step_x ? 3'd7 : 3'd0)) :
                          (map_y == (step_y ? 3'd7 : 3'd0));
    assign stop_step = step_outside || step_count == MAX_STEPS ||
                       (abs_x == 0 && abs_y == 0);

    assign div_start = (state == CHECK) && wall && !div_busy && !div_done;
    unsigned_divider distance_divider (
        .clk(clk), .rst(rst), .start(div_start),
        .numerator({crossed, 8'd0}),
        .denominator(last_side ? {9'd0, abs_y} : {9'd0, abs_x}),
        .busy(div_busy), .done(div_done), .quotient(distance_quotient)
    );

    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= WAIT;
        else
            state <= next_state;
    end

    always @(*) begin
        next_state = state;

        case (state)
            WAIT:  if (start) next_state = INIT;
            INIT:  next_state = STEP;
            STEP:  if (stop_step) next_state = DONE;
                   else           next_state = CHECK;
            CHECK: if (wall) begin
                       if (div_done) next_state = DONE;
                   end
                   else if (step_count == MAX_STEPS) next_state = DONE;
                   else                              next_state = STEP;
            DONE:  next_state = WAIT;
            default: next_state = WAIT;
        endcase
    end

    assign done = (state == DONE);

    //計算
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            map_x <= 0;
            map_y <= 0;
            last_side <= 0;
            wallDist <= 0;
            step_count <= 0;
            abs_x <= 0;
            abs_y <= 0;
            next_x <= 0;
            next_y <= 0;
            crossed <= 0;
            sideDistX <= 0;
            sideDistY <= 0;
            deltaDistX <= 0;
            deltaDistY <= 0;
            step_x <= 0;
            step_y <= 0;
        end
        else begin
            case (state)
                INIT: begin
                    map_x <= player_x[10:8];
                    map_y <= player_y[10:8];
                    step_count <= 0;
                    abs_x <= input_abs_x;
                    abs_y <= input_abs_y;
                    next_x <= {3'd0, first_x};
                    next_y <= {3'd0, first_y};
                    sideDistX <= first_x * input_abs_y;
                    sideDistY <= first_y * input_abs_x;
                    deltaDistX <= {input_abs_y, 8'd0};
                    deltaDistY <= {input_abs_x, 8'd0};
                    step_x <= !ray_x[10];
                    step_y <= !ray_y[10];
                end

                STEP: begin
                    if (stop_step)
                        wallDist <= 0;
                    else begin
                        step_count <= step_count + 1'b1;
                        if (step_on_x) begin
                            if (step_x)
                                map_x <= map_x + 1'b1;
                            else
                                map_x <= map_x - 1'b1;

                            // 原本 X 方向的更新
                            sideDistX <= sideDistX + {4'd0, deltaDistX};
                            next_x <= next_x + 12'd256;
                            crossed <= next_x;
                            last_side <= 1'b0;
                        end
                        else begin
                            if (step_y)
                                map_y <= map_y + 1'b1;
                            else
                                map_y <= map_y - 1'b1;

                            // 原本 Y 方向的更新
                            sideDistY <= sideDistY + {4'd0, deltaDistY};
                            next_y <= next_y + 12'd256;
                            crossed <= next_y;
                            last_side <= 1'b1;
                        end
                    end
                end

                CHECK: begin
                    if (wall && div_done)
                        wallDist <= (distance_quotient == 0) ? 20'd1 : distance_quotient;
                    else if (!wall && step_count == MAX_STEPS)
                        wallDist <= 0;
                end

                default: begin
                end
            endcase
        end
    end
endmodule
