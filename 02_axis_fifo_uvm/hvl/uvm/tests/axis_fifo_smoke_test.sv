// -----------------------------------------------------------------------------
// axis_fifo_smoke_test: first end-to-end check
// -----------------------------------------------------------------------------
// First check that the whole environment works end to end:
//   1. one 4-beat packet, counting data, sink always ready
//   2. 20 random packets of 1..2*DEPTH beats, source idle 30 %,
//      sink ready 70 % (so the FIFO fills and empties)
// -----------------------------------------------------------------------------

class axis_fifo_smoke_test extends axis_fifo_base_test;

    `uvm_component_utils(axis_fifo_smoke_test)

    function new(string name = "axis_fifo_smoke_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_traffic();
        `uvm_info("TEST", "step 1: one 4-beat packet", UVM_LOW)
        set_sink(100);
        send_packets(.n_packets(1), .min_len(4), .max_len(4), .incr_data(1));
        wait_drained();

        `uvm_info("TEST", "step 2: 20 random packets, random idle and backpressure", UVM_LOW)
        set_sink(70);
        send_packets(.n_packets(20), .min_len(1), .max_len(2 * DEPTH), .idle_pct(30));
    endtask

endclass
