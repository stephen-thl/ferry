// -----------------------------------------------------------------------------
// axis_fifo_reset_test: reset in the middle of traffic
// -----------------------------------------------------------------------------
// Reset in the middle of traffic (both sides together, as the DUT
// expects). Whatever is inside the FIFO is lost; the scoreboard drops it
// from the model on the reset, and everything sent afterwards must come
// out intact.
//   1. reset while the FIFO is full (sink stopped, source waiting)
//   2. reset at a random point while packets flow (FIFO usually partly
//      full, a packet usually half sent)
//   3. reset right after a handshake, with the next beat already on the bus
//   4. reset while idle (FIFO empty)
//   5. normal traffic afterwards
// The packet a reset cuts is dropped whole by the source driver; the
// sequence goes on with its next packet after the reset. Steps 1-3 send
// fixed-length packets and set scb.expect_pkt_len, so the scoreboard checks
// that the first packet out after each reset is a whole packet.
// -----------------------------------------------------------------------------

class axis_fifo_reset_test extends axis_fifo_base_test;

    `uvm_component_utils(axis_fifo_reset_test)

    function new(string name = "axis_fifo_reset_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    // n slave-port handshakes; returns on the edge of the last one
    task wait_handshakes(int unsigned n);
        while (n != 0) begin
            @(posedge s_vif.aclk);
            if (s_vif.handshake()) n--;
        end
    endtask

    task run_traffic();
        int unsigned wait_cycles;

        `uvm_info("TEST", "step 1: reset while full", UVM_LOW)
        set_sink(0);
        env.scb.expect_pkt_len = 3 * DEPTH / 2;
        fork
            send_packets(.n_packets(3), .min_len(3 * DEPTH / 2), .max_len(3 * DEPTH / 2));
        join_none
        wait_backpressure(10);
        reset_dut();
        set_sink(70);
        wait fork;
        wait_drained();

        `uvm_info("TEST", "step 2: reset at a random point in the traffic", UVM_LOW)
        set_sink(40);
        env.scb.expect_pkt_len = 7;
        fork
            send_packets(.n_packets(10), .min_len(7), .max_len(7), .idle_pct(20));
        join_none
        if (!std::randomize(wait_cycles) with { wait_cycles inside {[20:120]}; }) begin
            `uvm_fatal("TEST", "randomize() failed")
        end
        repeat (wait_cycles) @(posedge s_vif.aclk);
        reset_dut(2, 6);
        wait fork;
        wait_drained();

        `uvm_info("TEST", "step 3: reset right after a handshake", UVM_LOW)
        set_sink(100);
        env.scb.expect_pkt_len = DEPTH + 3;
        fork
            send_packets(.n_packets(4), .min_len(DEPTH + 3), .max_len(DEPTH + 3));
        join_none
        wait_handshakes(DEPTH / 2);
        reset_dut(3, 3);
        wait fork;
        wait_drained();

        env.scb.expect_pkt_len = 0;

        `uvm_info("TEST", "step 4: reset while idle", UVM_LOW)
        reset_dut();

        `uvm_info("TEST", "step 5: normal traffic after the resets", UVM_LOW)
        set_sink(70);
        send_packets(.n_packets(10), .min_len(1), .max_len(2 * DEPTH), .idle_pct(20));
    endtask

endclass
