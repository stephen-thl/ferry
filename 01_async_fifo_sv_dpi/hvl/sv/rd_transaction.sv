// -----------------------------------------------------------------------------
// rd_transaction: one accepted read
// -----------------------------------------------------------------------------
// One accepted read, as seen by rd_monitor.
// -----------------------------------------------------------------------------

class rd_transaction #(parameter DATASIZE = 8);

    logic                rinc;
    logic [DATASIZE-1:0] rdata;
    logic                rempty;
    logic                almost_empty;
    time                 timestamp;

    function new();
    endfunction

endclass
