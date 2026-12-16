// -----------------------------------------------------------------------------
// axis_fifo_random_test: fully random traffic
// -----------------------------------------------------------------------------
// Fully random traffic: n_rounds rounds (+ROUNDS=<n>, default 8), each with
// its own randomized source and sink settings:
//   packets 5..15 of lo..hi beats (1 <= lo <= hi <= 4*DEPTH),
//   source idle 0..80 % with gaps up to 1..16 cycles,
//   sink ready 10..100 %, max stall 0 (none) or 1..32 cycles.
// Run it with many seeds and clock ratios (see sim/common/testlist.txt).
// -----------------------------------------------------------------------------

class axis_fifo_random_test extends axis_fifo_base_test;

    `uvm_component_utils(axis_fifo_random_test)

    int unsigned n_rounds = 8;

    function new(string name = "axis_fifo_random_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_traffic();
        int unsigned n, lo, hi, idle, idle_mx, rdy, stall;

        void'($value$plusargs("ROUNDS=%d", n_rounds));

        for (int unsigned r = 0; r < n_rounds; r++) begin
            if (!std::randomize(n, lo, hi, idle, idle_mx, rdy, stall) with {
                    n       inside {[5:15]};
                    lo      inside {[1:4*DEPTH]};
                    hi      inside {[1:4*DEPTH]};
                    lo      <= hi;
                    idle    inside {[0:80]};
                    idle_mx inside {[1:16]};
                    rdy     inside {[10:100]};
                    stall   inside {[0:32]};
                })
                `uvm_fatal("TEST", "round settings randomize() failed")

            `uvm_info("TEST", $sformatf("round %0d: %0d packets of %0d..%0d beats, idle %0d%% (<= %0d), sink %0d%% (stall <= %0d)",
                                        r, n, lo, hi, idle, idle_mx, rdy, stall), UVM_LOW)
            set_sink(rdy, stall);
            send_packets(.n_packets(n), .min_len(lo), .max_len(hi), .idle_pct(idle), .max_idle(idle_mx));
        end
    endtask

endclass
