`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// fifo: Cummings-style asynchronous FIFO, top level
// -----------------------------------------------------------------------------

module fifo #(
    parameter int unsigned DATA_W = 8,
    parameter int unsigned ADDR_W = 4,
    parameter int unsigned DEPTH  = 1 << ADDR_W
) (
    // Write domain
    input  logic              wclk,
    input  logic              wrst_n,
    input  logic              winc,
    input  logic [DATA_W-1:0] wdata,
    output logic              wfull,
    output logic              almost_full,

    // Read domain
    input  logic              rclk,
    input  logic              rrst_n,
    input  logic              rinc,
    output logic [DATA_W-1:0] rdata,
    output logic              rempty,
    output logic              almost_empty
);

    // -------------------------------------------------------------------------
    // Internal signals
    // -------------------------------------------------------------------------
    logic [ADDR_W-1:0] waddr, raddr;
    logic [ADDR_W:0]   wptr, rptr;
    logic [ADDR_W:0]   wq2_rptr, rq2_wptr;

    // -------------------------------------------------------------------------
    // Memory interface
    // -------------------------------------------------------------------------
    fifomem_if #(
        .DATA_W (DATA_W),
        .ADDR_W (ADDR_W)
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
        .DATA_W (DATA_W),
        .ADDR_W (ADDR_W),
        .DEPTH  (DEPTH)
    ) u_fifomem (
        .mem_bus (mem_bus)
    );

    // -------------------------------------------------------------------------
    // CDC pointer synchronizers
    // -------------------------------------------------------------------------
    sync_r2w #(
        .ADDR_W (ADDR_W)
    ) u_sync_r2w (
        .*
    );

    sync_w2r #(
        .ADDR_W (ADDR_W)
    ) u_sync_w2r (
        .*
    );

    // -------------------------------------------------------------------------
    // Read pointer / empty logic
    // -------------------------------------------------------------------------
    rptr_empty #(
        .ADDR_W (ADDR_W),
        .DEPTH  (DEPTH)
    ) u_rptr_empty (
        .*
    );

    // -------------------------------------------------------------------------
    // Write pointer / full logic
    // -------------------------------------------------------------------------
    wptr_full #(
        .ADDR_W (ADDR_W),
        .DEPTH  (DEPTH)
    ) u_wptr_full (
        .*
    );

endmodule
