`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// rptr_empty: read pointer, rempty and almost_empty (read clock domain)
// -----------------------------------------------------------------------------

module rptr_empty #(
    parameter int unsigned ADDRSIZE = 4,
    parameter int unsigned DEPTH    = 16
) (
    input  logic                  rclk,
    input  logic                  rrst_n,
    input  logic                  rinc,
    input  logic [ADDRSIZE:0]     rq2_wptr,

    output logic [ADDRSIZE-1:0]   raddr,
    output logic [ADDRSIZE:0]     rptr,
    output logic                  rempty,
    output logic                  almost_empty
);

    // -------------------------------------------------------------------------
    // Local parameters
    // -------------------------------------------------------------------------
    localparam int unsigned ALMOST_EMPTY_LEVEL = DEPTH / 4;

    // -------------------------------------------------------------------------
    // Internal signals
    // -------------------------------------------------------------------------
    logic [ADDRSIZE:0] rbin;
    logic [ADDRSIZE:0] rbinnext;
    logic [ADDRSIZE:0] rgraynext;

    logic [ADDRSIZE:0] rq2_wbin;
    logic [ADDRSIZE:0] rused_next;

    logic rempty_val;
    logic almost_empty_val;

    // -------------------------------------------------------------------------
    // Read pointer
    // -------------------------------------------------------------------------
    assign raddr     = rbin[ADDRSIZE-1:0];
    assign rbinnext  = rbin + (rinc && !rempty);
    assign rgraynext = (rbinnext >> 1) ^ rbinnext;

    // -------------------------------------------------------------------------
    // Synchronized write pointer
    // -------------------------------------------------------------------------
    gray2bin #(
        .WIDTH (ADDRSIZE + 1)
    ) u_gray2bin (
        .binary (rq2_wbin),
        .gray   (rq2_wptr)
    );

    // -------------------------------------------------------------------------
    // Empty / almost-empty generation
    // -------------------------------------------------------------------------
    assign rempty_val       = (rgraynext == rq2_wptr);

    assign rused_next       = rq2_wbin - rbinnext;
    assign almost_empty_val = (rused_next <= ALMOST_EMPTY_LEVEL);

    // -------------------------------------------------------------------------
    // Read-domain registers
    // -------------------------------------------------------------------------
    always_ff @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n) begin
            rbin <= '0;
            rptr <= '0;
        end
        else begin
            rbin <= rbinnext;
            rptr <= rgraynext;
        end
    end

    always_ff @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n) begin
            rempty       <= 1'b1;
            almost_empty <= 1'b1;
        end
        else begin
            rempty       <= rempty_val;
            almost_empty <= almost_empty_val;
        end
    end

endmodule
