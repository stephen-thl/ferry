// -----------------------------------------------------------------------------
// axis_fifo_stream_test: full-rate streaming
// -----------------------------------------------------------------------------
// Full-rate streaming: source never idle, sink always ready.
//   1. 40 one-beat packets back to back
//   2. 10 packets of exactly DEPTH beats, then 10 of DEPTH+1..2*DEPTH
//   3. 5 long packets of 2*DEPTH+1..4*DEPTH beats
//   4. single-beat packets with long source gaps (the FIFO is empty when
//      each one arrives)
// With the default clocks the write side is faster, so the FIFO also
// fills up with the sink always ready; run with a slow write clock to keep
// it near empty instead.
// -----------------------------------------------------------------------------

class axis_fifo_stream_test extends axis_fifo_base_test;

    `uvm_component_utils(axis_fifo_stream_test)

    function new(string name = "axis_fifo_stream_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_traffic();
        set_sink(100);

        `uvm_info("TEST", "step 1: 40 one-beat packets back to back", UVM_LOW)
        send_packets(.n_packets(40), .min_len(1), .max_len(1), .incr_data(1));

        `uvm_info("TEST", "step 2: DEPTH-beat packets, then DEPTH+1..2*DEPTH", UVM_LOW)
        send_packets(.n_packets(10), .min_len(DEPTH), .max_len(DEPTH), .incr_data(1));
        send_packets(.n_packets(10), .min_len(DEPTH + 1), .max_len(2 * DEPTH), .incr_data(1));

        `uvm_info("TEST", "step 3: long packets, 2*DEPTH+1..4*DEPTH beats", UVM_LOW)
        send_packets(.n_packets(5), .min_len(2 * DEPTH + 1), .max_len(4 * DEPTH), .incr_data(1));

        `uvm_info("TEST", "step 4: one-beat packets into an empty FIFO", UVM_LOW)
        send_packets(.n_packets(10), .min_len(1), .max_len(1), .idle_pct(100), .max_idle(16), .incr_data(1));
    endtask

endclass
