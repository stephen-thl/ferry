`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// axis_fifo_env_pkg: environment package
// -----------------------------------------------------------------------------
// Environment for axis_async_fifo: scoreboard, env.
// -----------------------------------------------------------------------------

package axis_fifo_env_pkg;

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    import axis_fifo_params_pkg::*;
    import axis_pkg::*;

    `include "axis_fifo_scoreboard.sv"
    `include "axis_fifo_env.sv"

endpackage
