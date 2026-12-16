`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// fifo: Cummings-style asynchronous FIFO, top level
// -----------------------------------------------------------------------------

module fifo #(
    parameter int unsigned DATASIZE = 8,
    parameter int unsigned ADDRSIZE = 4
) (
    // Write domain
    input  logic                wclk,
    input  logic                wrst_n,
    input  logic                winc,
    input  logic [DATASIZE-1:0] wdata,
    output logic                wfull,
    output logic                almost_full,

    // Read domain
    input  logic                rclk,
    input  logic                rrst_n,
    input  logic                rinc,
    output logic [DATASIZE-1:0] rdata,
    output logic                rempty,
    output logic                almost_empty
);

    // -------------------------------------------------------------------------
    // Local parameters
    // -------------------------------------------------------------------------
    localparam int unsigned DEPTH = 1 << ADDRSIZE;

    // -------------------------------------------------------------------------
    // Internal signals
    // -------------------------------------------------------------------------
    logic [ADDRSIZE-1:0] waddr, raddr;
    logic [ADDRSIZE:0]   wptr, rptr;
    logic [ADDRSIZE:0]   wq2_rptr, rq2_wptr;

    // -------------------------------------------------------------------------
    // Memory interface
    // -------------------------------------------------------------------------
    fifomem_if #(
        .DATASIZE (DATASIZE),
        .ADDRSIZE (ADDRSIZE)
    ) mem_bus ();

    assign mem_bus.wclk   = wclk;
    assign mem_bus.wclken = winc;
    assign mem_bus.wfull  = wfull;
    assign mem_bus.waddr  = waddr;
    assign mem_bus.wdata  = wdata;
    assign mem_bus.raddr  = raddr;

    assign rdata = mem_bus.rdata;

    // -------------------------------------------------------------------------
    // FIFO memory
    // -------------------------------------------------------------------------
    fifomem #(
        .DATASIZE (DATASIZE),
        .ADDRSIZE (ADDRSIZE),
        .DEPTH    (DEPTH)
    ) u_fifomem (
        .mem_bus (mem_bus)
    );

    // -------------------------------------------------------------------------
    // CDC pointer synchronizers
    // -------------------------------------------------------------------------
    sync_r2w #(
        .ADDRSIZE (ADDRSIZE)
    ) u_sync_r2w (
        .*
    );

    sync_w2r #(
        .ADDRSIZE (ADDRSIZE)
    ) u_sync_w2r (
        .*
    );

    // -------------------------------------------------------------------------
    // Read pointer / empty logic
    // -------------------------------------------------------------------------
    rptr_empty #(
        .ADDRSIZE (ADDRSIZE),
        .DEPTH    (DEPTH)
    ) u_rptr_empty (
        .*
    );

    // -------------------------------------------------------------------------
    // Write pointer / full logic
    // -------------------------------------------------------------------------
    wptr_full #(
        .ADDRSIZE (ADDRSIZE),
        .DEPTH    (DEPTH)
    ) u_wptr_full (
        .*
    );

endmodule
