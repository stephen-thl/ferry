`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// axis_fifo_seq_pkg: sequence package
// -----------------------------------------------------------------------------
// Sequences for the axis_async_fifo testbench.
// -----------------------------------------------------------------------------

package axis_fifo_seq_pkg;

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    import axis_fifo_params_pkg::*;
    import axis_pkg::*;

    `include "axis_packet_seq.sv"

endpackage
