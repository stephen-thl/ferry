// -----------------------------------------------------------------------------
// wr_transaction: one accepted write
// -----------------------------------------------------------------------------
// One accepted write, as seen by wr_monitor.
// -----------------------------------------------------------------------------

class wr_transaction #(parameter DATASIZE = 8);

    logic                winc;
    logic [DATASIZE-1:0] wdata;
    logic                wfull;
    logic                almost_full;
    time                 timestamp;

    function new();
    endfunction

endclass
