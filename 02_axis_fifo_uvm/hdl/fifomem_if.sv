`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// fifomem_if: interface between the FIFO memory and the pointer logic
// -----------------------------------------------------------------------------

interface fifomem_if #(
    parameter int unsigned DATA_W = 8,
    parameter int unsigned ADDR_W = 4
);

    // -------------------------------------------------------------------------
    // Interface signals
    // -------------------------------------------------------------------------
    logic [DATA_W-1:0] wdata;
    logic [DATA_W-1:0] rdata;

    logic [ADDR_W-1:0] waddr;
    logic [ADDR_W-1:0] raddr;

    logic              wclken;
    logic              wfull;
    logic              wclk;

    // -------------------------------------------------------------------------
    // Memory modport
    // -------------------------------------------------------------------------
    modport mem (
        input  wclk,
        input  wclken,
        input  wfull,
        input  waddr,
        input  wdata,
        input  raddr,

        output rdata
    );

    // -------------------------------------------------------------------------
    // Controller modport
    // -------------------------------------------------------------------------
    modport ctrl (
        output wclk,
        output wclken,
        output wfull,
        output waddr,
        output wdata,
        output raddr,

        input  rdata
    );

endinterface
