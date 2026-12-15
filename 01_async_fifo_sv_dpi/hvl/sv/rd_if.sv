//----------------------------------------------------
// Project : Asynchronous FIFO
// File    : rd_if.sv
//----------------------------------------------------
// Read-side interface: rinc in, rdata / rempty / almost_empty out.
//----------------------------------------------------

interface rd_if #(
    parameter DATASIZE = 8
) (
    input logic rclk, rrst_n
);

    logic                rinc;
    logic [DATASIZE-1:0] rdata;
    logic                rempty;
    logic                almost_empty;

endinterface
