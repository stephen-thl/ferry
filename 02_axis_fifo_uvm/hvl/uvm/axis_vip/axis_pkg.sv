`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// axis_pkg: AXI4-Stream VIP package
// -----------------------------------------------------------------------------
// AXI4-Stream VIP: beat item, source / sink cfgs and agents.
// Widths come from axis_fifo_params_pkg.
// -----------------------------------------------------------------------------

package axis_pkg;

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    import axis_fifo_params_pkg::*;

    `include "axis_item.sv"
    `include "axis_cfg.sv"
    `include "axis_monitor.sv"
    `include "axis_source_driver.sv"
    `include "axis_sink_driver.sv"
    `include "axis_source_agent.sv"
    `include "axis_sink_agent.sv"

endpackage
