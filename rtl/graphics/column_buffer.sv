module column_buffer (
    input logic clk, rst, blank_start,
    input logic ready, write_column,
    input logic [6:0] write_address, read_address,
    input logic [11:0] write_data,
    output logic [11:0] read_data,
    output logic swapped
);
    logic [11:0] bank_a [0:79];
    logic [11:0] bank_b [0:79];
    logic front, valid;

    assign swapped = blank_start && ready && !rst;
    assign read_data = (!valid || read_address >= 7'd80) ? 12'd0 :
                       (front ? bank_b[read_address] : bank_a[read_address]);

    always @(posedge clk) begin
        if (rst) begin
            front <= 0;
            valid <= 0;
        end
        else begin
            if (write_column) begin
                if (front)
                    bank_a[write_address] <= write_data;
                else
                    bank_b[write_address] <= write_data;
            end
            if (swapped) begin
                front <= !front;
                valid <= 1;
            end
        end
    end
endmodule
