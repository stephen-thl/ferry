`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// sync_r2w: 2-flop synchronizer, read pointer into the write clock domain
// -----------------------------------------------------------------------------

module sync_r2w #(
    parameter int unsigned ADDRSIZE = 4
) (
    input  logic [ADDRSIZE:0] rptr,
    input  logic              wclk,
    input  logic              wrst_n,

    output logic [ADDRSIZE:0] wq2_rptr
);

    // -------------------------------------------------------------------------
    // Synchronizer registers
    // -------------------------------------------------------------------------
    logic [ADDRSIZE:0] wq1_rptr;

    // -------------------------------------------------------------------------
    // Read pointer synchronizer
    // -------------------------------------------------------------------------
    always_ff @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            wq1_rptr <= '0;
            wq2_rptr <= '0;
        end
        else begin
            wq1_rptr <= rptr;
            wq2_rptr <= wq1_rptr;
        end
    end

endmodule
