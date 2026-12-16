`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// wptr_full: write pointer, wfull and almost_full (write clock domain)
// -----------------------------------------------------------------------------

module wptr_full #(
    parameter int unsigned ADDRSIZE = 4,
    parameter int unsigned DEPTH    = 16
) (
    input  logic                  wclk,
    input  logic                  wrst_n,
    input  logic                  winc,
    input  logic [ADDRSIZE:0]     wq2_rptr,

    output logic [ADDRSIZE-1:0]   waddr,
    output logic [ADDRSIZE:0]     wptr,
    output logic                  wfull,
    output logic                  almost_full
);

    // -------------------------------------------------------------------------
    // Local parameters
    // -------------------------------------------------------------------------
    localparam int unsigned ALMOST_FULL_LEVEL = (DEPTH * 3) / 4;

    // -------------------------------------------------------------------------
    // Internal signals
    // -------------------------------------------------------------------------
    logic [ADDRSIZE:0] wbin;
    logic [ADDRSIZE:0] wbinnext;
    logic [ADDRSIZE:0] wgraynext;

    logic [ADDRSIZE:0] wq2_rbin;
    logic [ADDRSIZE:0] wused_next;

    logic wfull_val;
    logic almost_full_val;

    // -------------------------------------------------------------------------
    // Write pointer
    // -------------------------------------------------------------------------
    assign waddr     = wbin[ADDRSIZE-1:0];
    assign wbinnext  = wbin + (winc && !wfull);
    assign wgraynext = (wbinnext >> 1) ^ wbinnext;

    // -------------------------------------------------------------------------
    // Synchronized read pointer
    // -------------------------------------------------------------------------
    gray2bin #(
        .WIDTH (ADDRSIZE + 1)
    ) u_gray2bin (
        .binary (wq2_rbin),
        .gray   (wq2_rptr)
    );

    // -------------------------------------------------------------------------
    // Full / almost-full generation
    // -------------------------------------------------------------------------
    assign wfull_val       = (wgraynext == {~wq2_rptr[ADDRSIZE:ADDRSIZE-1], wq2_rptr[ADDRSIZE-2:0]});

    assign wused_next      = wbinnext - wq2_rbin;
    assign almost_full_val = (wused_next >= ALMOST_FULL_LEVEL);

    // -------------------------------------------------------------------------
    // Write-domain registers
    // -------------------------------------------------------------------------
    always_ff @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            wbin <= '0;
            wptr <= '0;
        end
        else begin
            wbin <= wbinnext;
            wptr <= wgraynext;
        end
    end

    always_ff @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            wfull       <= 1'b0;
            almost_full <= 1'b0;
        end
        else begin
            wfull       <= wfull_val;
            almost_full <= almost_full_val;
        end
    end

endmodule
