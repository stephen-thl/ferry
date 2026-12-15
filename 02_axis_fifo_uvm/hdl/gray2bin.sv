//----------------------------------------------------
// Project : Asynchronous FIFO with AXI4-Stream ports
// File    : gray2bin.sv
//----------------------------------------------------

module gray2bin #(
    parameter int unsigned DATA_W = 4
) (
    input  logic [DATA_W-1:0] gray,
    output logic [DATA_W-1:0] binary
);

    //--------------------------------------------------
    // Gray-to-binary conversion
    //--------------------------------------------------
    always_comb begin
        binary[DATA_W-1] = gray[DATA_W-1];

        for (int i = DATA_W-2; i >= 0; i--) begin
            binary[i] = binary[i+1] ^ gray[i];
        end
    end

endmodule
