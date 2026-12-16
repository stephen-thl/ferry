`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// gray2bin: Gray-code to binary converter
// -----------------------------------------------------------------------------

module gray2bin #(
    parameter int unsigned WIDTH = 4
) (
    input  logic [WIDTH-1:0] gray,
    output logic [WIDTH-1:0] binary
);

    // -------------------------------------------------------------------------
    // Gray-to-binary conversion
    // -------------------------------------------------------------------------
    always_comb begin
        binary[WIDTH-1] = gray[WIDTH-1];

        for (int i = WIDTH-2; i >= 0; i--) begin
            binary[i] = binary[i+1] ^ gray[i];
        end
    end

endmodule

// To convert a Gray code to binary,
// copy the most significant (leftmost) bit as is.
// Then, perform an XOR (exclusive OR) operation
// between this newly calculated binary bit and the next Gray code bit.
// Repeat this XOR process for each subsequent bit from left to right.
