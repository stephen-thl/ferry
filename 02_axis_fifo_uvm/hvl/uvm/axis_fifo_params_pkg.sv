`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// axis_fifo_params_pkg: widths and DUT options shared by the testbench
// -----------------------------------------------------------------------------
// One place for every width and DUT option the testbench uses.
//
// The UVM classes hold a plain "virtual axis_if" (the interface's default
// parameters, which come from here) instead of a parameterized class with a
// parameterized virtual interface, so the same code builds on both VCS
// and Verilator. To change a width, change it here (or with a define) and
// recompile; tb_top passes the same values to the DUT.
//
// Configurations:
//   default                 DATA_W = 8, ADDR_W = 4, no sideband
//   +define+AXIS_SIDEBAND   DATA_W = 32, tkeep/tstrb/tuser/tid/tdest all on
// -----------------------------------------------------------------------------

package axis_fifo_params_pkg;

`ifdef AXIS_SIDEBAND
    localparam int unsigned DATA_W  = 32;
    localparam bit          KEEP_EN = 1'b1;
    localparam bit          STRB_EN = 1'b1;
    localparam bit          USER_EN = 1'b1;
    localparam bit          ID_EN   = 1'b1;
    localparam bit          DEST_EN = 1'b1;
    localparam int unsigned USER_W  = 4;
    localparam int unsigned ID_W    = 4;
    localparam int unsigned DEST_W  = 4;
`else
    localparam int unsigned DATA_W  = 8;
    localparam bit          KEEP_EN = 1'b0;
    localparam bit          STRB_EN = 1'b0;
    localparam bit          USER_EN = 1'b0;
    localparam bit          ID_EN   = 1'b0;
    localparam bit          DEST_EN = 1'b0;
    localparam int unsigned USER_W  = 1;
    localparam int unsigned ID_W    = 1;
    localparam int unsigned DEST_W  = 1;
`endif

    localparam int unsigned ADDR_W  = 4;
    localparam int unsigned DEPTH   = 1 << ADDR_W;  // must be 2**ADDR_W (gray-code pointers)
    localparam int unsigned BYTE_W  = 8;
    localparam int unsigned KEEP_W  = (DATA_W + BYTE_W - 1) / BYTE_W;

    // fill levels of the DUT's almost flags
    localparam int unsigned ALMOST_FULL_LEVEL  = (DEPTH * 3) / 4;
    localparam int unsigned ALMOST_EMPTY_LEVEL = DEPTH / 4;

endpackage
