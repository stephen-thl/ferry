`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// tb_top: UVM top: clocks, resets, DUT, run_test()
// -----------------------------------------------------------------------------
// UVM top: clocks, resets, the DUT, two axis_if instances, run_test().
//
//   s_aclk : 10 ns (100 MHz), slave port  -- override with +S_PERIOD_PS=<ps>
//   m_aclk : 15 ns (~67 MHz), master port -- override with +M_PERIOD_PS=<ps>
//   m_aclk starts 1 ns late, so the two clocks never share an edge.
//
// Both resets are asserted together at time 0 and released synchronously
// to their own clock (axis_fifo_rst_if); a test can reset again later
// through the "rst_vif" virtual interface.
//
// Waveform: +define+FSDB -> tb_top.fsdb (VCS), +define+VCD -> tb_top.vcd
// (Verilator). +NO_WAVE skips the dump, +WAVEFILE=<name> renames it.
// -----------------------------------------------------------------------------

module tb_top;

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    import axis_fifo_params_pkg::*;
    import axis_fifo_test_pkg::*;

    // -------------------------------------------------------------------------
    // Clocks
    // -------------------------------------------------------------------------
    logic s_aclk = 1'b0;
    logic m_aclk = 1'b0;

    int unsigned s_period_ps = 10_000;
    int unsigned m_period_ps = 15_000;

    initial begin
        void'($value$plusargs("S_PERIOD_PS=%d", s_period_ps));
        void'($value$plusargs("M_PERIOD_PS=%d", m_period_ps));
        `uvm_info("TB_TOP", $sformatf("s_aclk %0d ps, m_aclk %0d ps", s_period_ps, m_period_ps), UVM_LOW)
        fork
            forever #(s_period_ps * 1ps / 2) s_aclk = ~s_aclk;
            begin
                #1ns;
                forever #(m_period_ps * 1ps / 2) m_aclk = ~m_aclk;
            end
        join_none
    end

    // -------------------------------------------------------------------------
    // Resets
    // -------------------------------------------------------------------------
    // power-on reset here; tests can pulse it again through "rst_vif"
    axis_fifo_rst_if rst_if (.s_aclk(s_aclk), .m_aclk(m_aclk));

    logic s_aresetn;
    logic m_aresetn;

    assign s_aresetn = rst_if.s_aresetn;
    assign m_aresetn = rst_if.m_aresetn;

    initial rst_if.pulse(4, 4);

    // -------------------------------------------------------------------------
    // Interfaces
    // -------------------------------------------------------------------------
    axis_if s_if (.aclk(s_aclk), .aresetn(s_aresetn));
    axis_if m_if (.aclk(m_aclk), .aresetn(m_aresetn));

    logic s_almost_full;
    logic m_almost_empty;

    // -------------------------------------------------------------------------
    // DUT
    // -------------------------------------------------------------------------
    axis_async_fifo #(
        .DATA_W  (DATA_W),
        .ADDR_W  (ADDR_W),
        .DEPTH   (DEPTH),
        .KEEP_EN (KEEP_EN),
        .STRB_EN (STRB_EN),
        .USER_EN (USER_EN),
        .USER_W  (USER_W),
        .ID_EN   (ID_EN),
        .ID_W    (ID_W),
        .DEST_EN (DEST_EN),
        .DEST_W  (DEST_W)
    ) u_dut (
        .s_aclk         (s_aclk),
        .s_aresetn      (s_aresetn),
        .s_axis_tvalid  (s_if.tvalid),
        .s_axis_tready  (s_if.tready),
        .s_axis_tdata   (s_if.tdata),
        .s_axis_tlast   (s_if.tlast),
        .s_axis_tkeep   (s_if.tkeep),
        .s_axis_tstrb   (s_if.tstrb),
        .s_axis_tuser   (s_if.tuser),
        .s_axis_tid     (s_if.tid),
        .s_axis_tdest   (s_if.tdest),
        .s_almost_full  (s_almost_full),

        .m_aclk         (m_aclk),
        .m_aresetn      (m_aresetn),
        .m_axis_tvalid  (m_if.tvalid),
        .m_axis_tready  (m_if.tready),
        .m_axis_tdata   (m_if.tdata),
        .m_axis_tlast   (m_if.tlast),
        .m_axis_tkeep   (m_if.tkeep),
        .m_axis_tstrb   (m_if.tstrb),
        .m_axis_tuser   (m_if.tuser),
        .m_axis_tid     (m_if.tid),
        .m_axis_tdest   (m_if.tdest),
        .m_almost_empty (m_almost_empty)
    );

    // -------------------------------------------------------------------------
    // UVM
    // -------------------------------------------------------------------------
    initial begin
        uvm_config_db #(virtual axis_if)::set(null, "uvm_test_top", "s_vif", s_if);
        uvm_config_db #(virtual axis_if)::set(null, "uvm_test_top", "m_vif", m_if);
        uvm_config_db #(virtual axis_fifo_rst_if)::set(null, "uvm_test_top", "rst_vif", rst_if);
        run_test();
    end

    // -------------------------------------------------------------------------
    // Waveform: FSDB with +define+FSDB (VCS + Verdi), VCD with +define+VCD
    // (Verilator + Surfer). +NO_WAVE skips the dump; +WAVEFILE=<name> sets the
    // file (default tb_top.fsdb / tb_top.vcd).
    // -------------------------------------------------------------------------
    initial begin
        string wavefile;
        if (!$test$plusargs("NO_WAVE")) begin
`ifdef FSDB
            if (!$value$plusargs("WAVEFILE=%s", wavefile)) begin
                wavefile = "tb_top.fsdb";
            end
            $fsdbDumpfile(wavefile);
            $fsdbDumpvars(0, tb_top, "+all");
`elsif VCD
            if (!$value$plusargs("WAVEFILE=%s", wavefile)) begin
                wavefile = "tb_top.vcd";
            end
            $dumpfile(wavefile);
            $dumpvars(0, tb_top);
`endif
        end
    end

endmodule
