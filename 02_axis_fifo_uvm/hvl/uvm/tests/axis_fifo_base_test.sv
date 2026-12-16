// -----------------------------------------------------------------------------
// axis_fifo_base_test: base test: env, cfgs, drain and pass / fail report
// -----------------------------------------------------------------------------
// Builds the env and the two agent cfgs, then in run_phase:
//   1. waits until both resets are released (tb_top resets at time 0)
//   2. run_traffic()  -- overridden by each test
//   3. waits until every accepted beat has come out (drain), or times out
// report_phase prints "TEST PASSED" / "TEST FAILED" (the Makefiles grep it).
//
// Virtual interfaces come from tb_top through the config db:
//   "s_vif" : slave port (s_aclk),  "m_vif" : master port (m_aclk)
//   "rst_vif" : both resets, for reset_dut()
// Helpers for the tests: send_packets() (blocking; call it with named
// arguments), set_sink(), reset_dut(), wait_backpressure() (the FIFO is
// full and the source is stalled) and wait_drained().
//
// Plusargs: +PRINT_TOPOLOGY  print the testbench topology
// -----------------------------------------------------------------------------

class axis_fifo_base_test extends uvm_test;

    `uvm_component_utils(axis_fifo_base_test)

    axis_fifo_env   env;
    axis_source_cfg s_cfg;
    axis_sink_cfg   m_cfg;
    virtual axis_if s_vif;
    virtual axis_if m_vif;
    virtual axis_fifo_rst_if rst_vif;

    // drain: m_aclk cycles of quiet after the model is empty, and the limit
    // for the whole drain
    int unsigned drain_quiet_cycles = 20;
    time         drain_timeout      = 200us;

    function new(string name = "axis_fifo_base_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db #(virtual axis_if)::get(this, "", "s_vif", s_vif)) begin
            `uvm_fatal("NOVIF", "s_vif not set by tb_top")
        end
        if (!uvm_config_db #(virtual axis_if)::get(this, "", "m_vif", m_vif)) begin
            `uvm_fatal("NOVIF", "m_vif not set by tb_top")
        end
        if (!uvm_config_db #(virtual axis_fifo_rst_if)::get(this, "", "rst_vif", rst_vif)) begin
            `uvm_fatal("NOVIF", "rst_vif not set by tb_top")
        end

        s_cfg     = axis_source_cfg::type_id::create("s_cfg");
        s_cfg.vif = s_vif;
        m_cfg     = axis_sink_cfg::type_id::create("m_cfg");
        m_cfg.vif = m_vif;

        uvm_config_db #(axis_source_cfg)::set(this, "env", "s_cfg", s_cfg);
        uvm_config_db #(axis_sink_cfg)::set(this, "env", "m_cfg", m_cfg);

        env = axis_fifo_env::type_id::create("env", this);

        uvm_top.set_timeout(10ms, 0);
    endfunction

    function void end_of_elaboration_phase(uvm_phase phase);
        if ($test$plusargs("PRINT_TOPOLOGY")) begin
            uvm_top.print_topology();
        end
    endfunction

    task run_phase(uvm_phase phase);
        phase.raise_objection(this);

        wait_reset_done();
        run_traffic();
        wait_drained();

        phase.drop_objection(this);
    endtask

    // -------------------------------------------------------------------------
    // helpers for the tests
    // -------------------------------------------------------------------------

    virtual task run_traffic();
    endtask

    task wait_reset_done();
        @(posedge s_vif.aclk iff s_vif.aresetn);
        @(posedge m_vif.aclk iff m_vif.aresetn);
        repeat (2) @(posedge s_vif.aclk);
    endtask

    // n_packets packets of min_len..max_len beats on the slave port; before
    // idle_pct % of the beats the source idles 1..max_idle cycles
    task send_packets(int unsigned n_packets, int unsigned min_len, int unsigned max_len,
                      int unsigned idle_pct = 0, int unsigned max_idle = 3,
                      bit incr_data = 0);
        axis_packet_seq seq = axis_packet_seq::type_id::create("seq");
        if (!seq.randomize() with { n_packets == local::n_packets;
                                    min_len   == local::min_len;
                                    max_len   == local::max_len; })
            `uvm_fatal("TEST", "axis_packet_seq randomize() failed")
        seq.incr_data  = incr_data;
        s_cfg.idle_pct = idle_pct;
        s_cfg.max_idle = max_idle;
        s_cfg.check();
        seq.start(env.s_agt.sqr);
    endtask

    // sink backpressure: tready high ready_pct % of the cycles, never low for
    // more than max_stall cycles in a row (0 = no limit)
    function void set_sink(int unsigned ready_pct, int unsigned max_stall = 0);
        m_cfg.ready_pct = ready_pct;
        m_cfg.max_stall = max_stall;
        m_cfg.check();
    endfunction

    // reset both sides in the middle of whatever is running
    // Asserted between clock edges (just after a falling s_aclk edge, and
    // the default m_aclk never has an edge there): an asynchronous reset on
    // a clock edge leaves the DUT flops and the monitors racing on that edge.
    task reset_dut(int unsigned s_cycles = 4, int unsigned m_cycles = 4);
        @(negedge s_vif.aclk);
        #1ps;
        `uvm_info("TEST", $sformatf("reset (scoreboard holds %0d beats)", env.scb.pending()), UVM_LOW)
        rst_vif.pulse(s_cycles, m_cycles);
        repeat (2) @(posedge s_vif.aclk);
    endtask

    // the source has been waiting for tready for n s_aclk cycles in a row
    // (FIFO full); gives up after limit cycles
    task wait_backpressure(int unsigned n, int unsigned limit = 10000);
        int unsigned run = 0;
        for (int unsigned c = 0; c < limit && run < n; c++) begin
            @(posedge s_vif.aclk);
            if (s_vif.aresetn && s_vif.tvalid && !s_vif.tready) run++;
            else                                                 run = 0;
        end
        if (run < n) begin
            `uvm_error("TEST", $sformatf("no backpressure of %0d cycles within %0d cycles: the FIFO never filled up", n, limit))
        end
    endtask

    // every accepted beat has come out and the master port has been quiet
    // for drain_quiet_cycles; gives up after drain_timeout
    task wait_drained();
        int unsigned quiet = 0;
        time         t_end = $time + drain_timeout;
        while (quiet < drain_quiet_cycles) begin
            @(posedge m_vif.aclk);
            if ($time > t_end) begin
                `uvm_error("DRAIN", $sformatf("FIFO did not drain within %0t, %0d beats still expected",
                                              drain_timeout, env.scb.pending()))
                return;
            end
            if (env.scb.pending() == 0 && !m_vif.tvalid) quiet++;
            else                                          quiet = 0;
        end
    endtask

    // -------------------------------------------------------------------------
    // result
    // -------------------------------------------------------------------------
    function void report_phase(uvm_phase phase);
        uvm_report_server svr = uvm_report_server::get_server();
        int unsigned n_bad = svr.get_severity_count(UVM_ERROR) + svr.get_severity_count(UVM_FATAL);

        if (n_bad == 0) begin
            `uvm_info("RESULT", "************************", UVM_NONE)
            `uvm_info("RESULT", "       TEST PASSED      ", UVM_NONE)
            `uvm_info("RESULT", "************************", UVM_NONE)
        end
        else begin
            `uvm_info("RESULT", "************************", UVM_NONE)
            `uvm_info("RESULT", $sformatf("  TEST FAILED (%0d errors)", n_bad), UVM_NONE)
            `uvm_info("RESULT", "************************", UVM_NONE)
        end
    endfunction

endclass
