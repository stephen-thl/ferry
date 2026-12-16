`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// axis_if: one AXI4-Stream channel
// -----------------------------------------------------------------------------
// One AXI4-Stream channel. The same interface is used for both DUT ports:
//
//   slave port  (s_*): the UVM source driver drives tvalid + payload,
//                      the DUT drives tready
//   master port (m_*): the DUT drives tvalid + payload,
//                      the UVM sink driver drives tready
//
// Each signal therefore has exactly one driver in each instance. Drivers
// write with nonblocking assignments right after a rising edge, so the DUT
// and the monitors see stable values at the next rising edge.
// -----------------------------------------------------------------------------

interface axis_if
    import axis_fifo_params_pkg::*;
#(
    parameter int unsigned DW  = DATA_W,
    parameter int unsigned KW  = KEEP_W,
    parameter int unsigned UW  = USER_W,
    parameter int unsigned IW  = ID_W,
    parameter int unsigned DSW = DEST_W
) (
    input logic aclk,
    input logic aresetn
);

    logic           tvalid;
    logic           tready;
    logic [DW-1:0]  tdata;
    logic           tlast;
    logic [KW-1:0]  tkeep;
    logic [KW-1:0]  tstrb;
    logic [UW-1:0]  tuser;
    logic [IW-1:0]  tid;
    logic [DSW-1:0] tdest;

    // a beat moves on this edge
    function automatic bit handshake();
        return aresetn && tvalid && tready;
    endfunction

endinterface
