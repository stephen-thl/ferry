`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// fifomem_if: interface between the FIFO memory and the pointer logic
// -----------------------------------------------------------------------------

interface fifomem_if #(
    parameter int unsigned DATASIZE = 8,
    parameter int unsigned ADDRSIZE = 4
);

    // -------------------------------------------------------------------------
    // Interface signals
    // -------------------------------------------------------------------------
    logic [DATASIZE-1:0] wdata;
    logic [DATASIZE-1:0] rdata;

    logic [ADDRSIZE-1:0] waddr;
    logic [ADDRSIZE-1:0] raddr;

    logic                wclken;
    logic                wfull;
    logic                wclk;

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
