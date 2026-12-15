//----------------------------------------------------
// Project : Asynchronous FIFO with AXI4-Stream ports
// File    : fifomem.sv
//----------------------------------------------------

module fifomem #(
    parameter int unsigned DATA_W = 8,
    parameter int unsigned ADDR_W = 4,
    parameter int unsigned DEPTH  = 1 << ADDR_W
) (
    fifomem_if.mem mem_bus
);

    //--------------------------------------------------
    // Memory array
    //--------------------------------------------------
    logic [DATA_W-1:0] mem [0:DEPTH-1];

    //--------------------------------------------------
    // Asynchronous read
    //--------------------------------------------------
    assign mem_bus.rdata = mem[mem_bus.raddr];

    //--------------------------------------------------
    // Synchronous write
    //--------------------------------------------------
    always_ff @(posedge mem_bus.wclk) begin
        if (mem_bus.wclken && !mem_bus.wfull) begin
            mem[mem_bus.waddr] <= mem_bus.wdata;
        end
    end

endmodule
