module heading_lut (
    input logic [4:0] heading,
    output logic signed [10:0] x, y
);
    // Q8 unit vectors sampled every 11.25 degrees. Positive Y points down.
    always @(*) begin
        case (heading)
            5'd0: begin x = 11'sd256; y = 11'sd0; end
            5'd1: begin x = 11'sd251; y = 11'sd50; end
            5'd2: begin x = 11'sd237; y = 11'sd98; end
            5'd3: begin x = 11'sd213; y = 11'sd142; end
            5'd4: begin x = 11'sd181; y = 11'sd181; end
            5'd5: begin x = 11'sd142; y = 11'sd213; end
            5'd6: begin x = 11'sd98; y = 11'sd237; end
            5'd7: begin x = 11'sd50; y = 11'sd251; end
            5'd8: begin x = 11'sd0; y = 11'sd256; end
            5'd9: begin x = -11'sd50; y = 11'sd251; end
            5'd10: begin x = -11'sd98; y = 11'sd237; end
            5'd11: begin x = -11'sd142; y = 11'sd213; end
            5'd12: begin x = -11'sd181; y = 11'sd181; end
            5'd13: begin x = -11'sd213; y = 11'sd142; end
            5'd14: begin x = -11'sd237; y = 11'sd98; end
            5'd15: begin x = -11'sd251; y = 11'sd50; end
            5'd16: begin x = -11'sd256; y = 11'sd0; end
            5'd17: begin x = -11'sd251; y = -11'sd50; end
            5'd18: begin x = -11'sd237; y = -11'sd98; end
            5'd19: begin x = -11'sd213; y = -11'sd142; end
            5'd20: begin x = -11'sd181; y = -11'sd181; end
            5'd21: begin x = -11'sd142; y = -11'sd213; end
            5'd22: begin x = -11'sd98; y = -11'sd237; end
            5'd23: begin x = -11'sd50; y = -11'sd251; end
            5'd24: begin x = 11'sd0; y = -11'sd256; end
            5'd25: begin x = 11'sd50; y = -11'sd251; end
            5'd26: begin x = 11'sd98; y = -11'sd237; end
            5'd27: begin x = 11'sd142; y = -11'sd213; end
            5'd28: begin x = 11'sd181; y = -11'sd181; end
            5'd29: begin x = 11'sd213; y = -11'sd142; end
            5'd30: begin x = 11'sd237; y = -11'sd98; end
            5'd31: begin x = 11'sd251; y = -11'sd50; end
            default: begin x = 11'sd256; y = 0; end
        endcase
    end
endmodule
