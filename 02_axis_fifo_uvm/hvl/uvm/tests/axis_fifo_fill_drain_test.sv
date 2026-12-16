// -----------------------------------------------------------------------------
// axis_fifo_fill_drain_test: fill to full, drain to empty
// -----------------------------------------------------------------------------
// Full and empty, on purpose:
//   1. sink stopped, source bursts 2*DEPTH beats: the FIFO takes DEPTH
//      beats back to back, goes full and the source waits (long
//      backpressure); then the sink opens fully and the FIFO drains in one
//      burst down to empty
//   2. same fill, drained with a 50 % sink
//   3. fill to just below full (DEPTH-1 beats), then drain
// Closes: full / full release, DEPTH-long write and read bursts, pops at
// level DEPTH after a long stall, full -> empty.
// -----------------------------------------------------------------------------

class axis_fifo_fill_drain_test extends axis_fifo_base_test;

    `uvm_component_utils(axis_fifo_fill_drain_test)

    function new(string name = "axis_fifo_fill_drain_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    // Fill with the sink stopped, then drain at drain_pct. Below DEPTH the
    // packet is fully accepted while the sink is stopped, so the sequence
    // ends on its own (item_done comes after each handshake). At DEPTH or
    // more it can only end once the sink opens, so wait for the source to
    // stall on a full FIFO instead.
    task fill_then_drain(int unsigned beats, int unsigned drain_pct);
        set_sink(0);
        if (beats < DEPTH) begin
            send_packets(.n_packets(1), .min_len(beats), .max_len(beats));
            set_sink(drain_pct);
        end
        else begin
            fork
                send_packets(.n_packets(1), .min_len(beats), .max_len(beats));
            join_none
            wait_backpressure(20);
            set_sink(drain_pct);
            wait fork;
        end
        wait_drained();
    endtask

    task run_traffic();
        `uvm_info("TEST", "step 1: fill to full, drain at full speed", UVM_LOW)
        fill_then_drain(2 * DEPTH, 100);

        `uvm_info("TEST", "step 2: fill to full, drain with a 50 % sink", UVM_LOW)
        fill_then_drain(2 * DEPTH, 50);

        `uvm_info("TEST", "step 3: fill to DEPTH-1, drain", UVM_LOW)
        fill_then_drain(DEPTH - 1, 100);

        set_sink(100);
    endtask

endclass
