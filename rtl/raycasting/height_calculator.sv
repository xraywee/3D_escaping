module height_calculator (
    input logic clk, rst, start,
    input logic [19:0] wallDist,
    output logic done,
    output logic [7:0] half_height
);
    logic [19:0] projected;
    // Half of a unit wall projected at a focal length of 480 pixels.
    unsigned_divider projection (
        .clk(clk), .rst(rst), .start(start), .numerator(20'd61440),
        .denominator(wallDist), .busy(), .done(done), .quotient(projected)
    );

    always @(*) begin
        if (projected > 20'd240)
            half_height = 8'd240;
        else if (projected == 0 && wallDist != 0)
            half_height = 8'd1;
        else
            half_height = projected[7:0];
    end
endmodule
