`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// axis_fifo_test_pkg: test package
// -----------------------------------------------------------------------------
// Tests for the axis_async_fifo testbench (+UVM_TESTNAME=<class>).
// -----------------------------------------------------------------------------

package axis_fifo_test_pkg;

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    import axis_fifo_params_pkg::*;
    import axis_pkg::*;
    import axis_fifo_env_pkg::*;
    import axis_fifo_seq_pkg::*;

    `include "axis_fifo_base_test.sv"
    `include "axis_fifo_smoke_test.sv"
    `include "axis_fifo_fill_drain_test.sv"
    `include "axis_fifo_backpressure_test.sv"
    `include "axis_fifo_stream_test.sv"
    `include "axis_fifo_reset_test.sv"
    `include "axis_fifo_random_test.sv"

endpackage
