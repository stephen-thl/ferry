//----------------------------------------------------
// Project : Asynchronous FIFO
// File    : wr_if.sv
//----------------------------------------------------
// Write-side interface: winc / wdata in, wfull / almost_full out.
//----------------------------------------------------

interface wr_if #(
    parameter DATASIZE = 8
) (
    input logic wclk, wrst_n
);

    logic                winc;
    logic [DATASIZE-1:0] wdata;
    logic                wfull;
    logic                almost_full;

endinterface
