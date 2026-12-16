`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// gray2bin: Gray-code to binary converter
// -----------------------------------------------------------------------------

module gray2bin #(
    parameter int unsigned DATA_W = 4
) (
    input  logic [DATA_W-1:0] gray,
    output logic [DATA_W-1:0] binary
);

    // -------------------------------------------------------------------------
    // Gray-to-binary conversion
    // -------------------------------------------------------------------------
    always_comb begin
        binary[DATA_W-1] = gray[DATA_W-1];

        for (int i = DATA_W-2; i >= 0; i--) begin
            binary[i] = binary[i+1] ^ gray[i];
        end
    end

endmodule
