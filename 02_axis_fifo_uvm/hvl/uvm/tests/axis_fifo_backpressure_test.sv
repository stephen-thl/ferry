// -----------------------------------------------------------------------------
// axis_fifo_backpressure_test: slow and bursty sinks
// -----------------------------------------------------------------------------
// Slow and bursty sinks against different sources:
//   1. slow source (idle 90 %, gaps up to 16 cycles) + sink ready 10 %:
//      long sink stalls while the FIFO holds only a few beats
//   2. fast source + sink ready 10 %: long stalls with the FIFO high / full
//   3. fast source + sink ready 50 %, never low for more than 4 cycles
// Closes: sink stall short / long / huge at every fill level.
// -----------------------------------------------------------------------------

class axis_fifo_backpressure_test extends axis_fifo_base_test;

    `uvm_component_utils(axis_fifo_backpressure_test)

    function new(string name = "axis_fifo_backpressure_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_traffic();
        `uvm_info("TEST", "step 1: slow source, sink ready 10 %", UVM_LOW)
        set_sink(10);
        send_packets(.n_packets(15), .min_len(1), .max_len(DEPTH), .idle_pct(90), .max_idle(16));

        `uvm_info("TEST", "step 2: fast source, sink ready 10 %", UVM_LOW)
        set_sink(10);
        send_packets(.n_packets(10), .min_len(1), .max_len(2 * DEPTH));

        `uvm_info("TEST", "step 3: fast source, sink ready 50 %, stall <= 4", UVM_LOW)
        set_sink(50, 4);
        send_packets(.n_packets(10), .min_len(1), .max_len(2 * DEPTH), .idle_pct(10));

        wait_drained();
        set_sink(100);
    endtask

endclass
