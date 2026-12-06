module button_filter #(
    parameter integer STABLE_CYCLES = 503750
) (
    input logic clk, rst, raw_button,
    output logic pressed
);
    localparam integer COUNT_WIDTH = (STABLE_CYCLES < 2) ? 1 : $clog2(STABLE_CYCLES);
    (* ASYNC_REG = "TRUE" *) logic [1:0] sync;
    logic [COUNT_WIDTH-1:0] count;

    always @(posedge clk) begin
        if (rst) begin
            sync <= 0;
            count <= 0;
            pressed <= 0;
        end
        else begin
            sync <= {sync[0], raw_button};
            if (sync[1] == pressed)
                count <= 0;
            else if (count == COUNT_WIDTH'(STABLE_CYCLES - 1)) begin
                pressed <= sync[1];
                count <= 0;
            end
            else
                count <= count + 1'b1;
        end
    end
endmodule
