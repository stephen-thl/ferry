`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// fifomem: dual-port FIFO memory (write on wclk, asynchronous read)
// -----------------------------------------------------------------------------

module fifomem #(
    parameter int unsigned DATASIZE = 8,
    parameter int unsigned ADDRSIZE = 4,
    parameter int unsigned DEPTH    = 1 << ADDRSIZE
) (
    fifomem_if.mem mem_bus
);

    // -------------------------------------------------------------------------
    // Memory array
    // -------------------------------------------------------------------------
    logic [DATASIZE-1:0] mem [0:DEPTH-1];

    // -------------------------------------------------------------------------
    // Asynchronous read
    // -------------------------------------------------------------------------
    assign mem_bus.rdata = mem[mem_bus.raddr];

    // -------------------------------------------------------------------------
    // Bug injection (simulation only, +define+BUG_INJECT)
    // +drop_nth=N drops every Nth accepted write: the write pointer still
    // advances but the word is never stored. no plusarg means no bug.
    // Without the define the logic does not exist.
    // -------------------------------------------------------------------------
    logic drop;
`ifdef BUG_INJECT
    int   drop_nth;   // 0 = bug off
    int   wr_count;   // accepted writes since the start of simulation

    initial begin
        if ($value$plusargs("drop_nth=%d", drop_nth)) begin
            $display("[BUG] dropping every %0dth write", drop_nth);
        end
    end

    assign drop = (drop_nth > 0) && (wr_count % drop_nth == drop_nth - 1);

    always_ff @(posedge mem_bus.wclk) begin
        if (mem_bus.wclken && !mem_bus.wfull) begin
            wr_count <= wr_count + 1;
        end
    end
`else
    assign drop = 1'b0;
`endif

    // -------------------------------------------------------------------------
    // Synchronous write
    // -------------------------------------------------------------------------
    always_ff @(posedge mem_bus.wclk) begin
        if (mem_bus.wclken && !mem_bus.wfull) begin
            if (!drop) begin
                mem[mem_bus.waddr] <= mem_bus.wdata;
            end
        end
    end

endmodule
