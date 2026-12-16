`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// sync_w2r: 2-flop synchronizer, write pointer into the read clock domain
// -----------------------------------------------------------------------------

module sync_w2r #(
    parameter int unsigned ADDRSIZE = 4
) (
    input  logic [ADDRSIZE:0] wptr,
    input  logic              rclk,
    input  logic              rrst_n,

    output logic [ADDRSIZE:0] rq2_wptr
);

    // -------------------------------------------------------------------------
    // Synchronizer registers
    // -------------------------------------------------------------------------
    logic [ADDRSIZE:0] rq1_wptr;

    // -------------------------------------------------------------------------
    // Write pointer synchronizer
    // -------------------------------------------------------------------------
    always_ff @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n) begin
            rq1_wptr <= '0;
            rq2_wptr <= '0;
        end
        else begin
            rq1_wptr <= wptr;
            rq2_wptr <= rq1_wptr;
        end
    end

endmodule
