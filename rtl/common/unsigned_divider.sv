module unsigned_divider #(
    parameter integer WIDTH = 20
) (
    input logic clk, rst, start,
    input logic [WIDTH-1:0] numerator, denominator,
    output logic busy, done,
    output logic [WIDTH-1:0] quotient
);
    localparam integer COUNT_WIDTH = $clog2(WIDTH + 1);
    logic [COUNT_WIDTH-1:0] remaining;
    logic [WIDTH-1:0] divisor, remainder, work;
    logic [WIDTH:0] shifted, difference;
    logic fits;

    assign shifted = {remainder, work[WIDTH-1]};
    assign difference = shifted - {1'b0, divisor};
    assign fits = !difference[WIDTH];
    assign busy = remaining != 0;

    always @(posedge clk) begin
        if (rst) begin
            remaining <= 0;
            divisor <= 0;
            remainder <= 0;
            work <= 0;
            quotient <= 0;
            done <= 0;
        end
        else begin
            done <= 0;
            if (start && !busy) begin
                if (denominator == 0) begin
                    quotient <= 0;
                    done <= 1;
                end
                else begin
                    remaining <= COUNT_WIDTH'(WIDTH);
                    divisor <= denominator;
                    remainder <= 0;
                    work <= numerator;
                end
            end
            else if (busy) begin
                remainder <= fits ? difference[WIDTH-1:0] : shifted[WIDTH-1:0];
                work <= {work[WIDTH-2:0], fits};
                remaining <= remaining - 1'b1;
                if (remaining == 1) begin
                    quotient <= {work[WIDTH-2:0], fits};
                    done <= 1;
                end
            end
        end
    end
endmodule

