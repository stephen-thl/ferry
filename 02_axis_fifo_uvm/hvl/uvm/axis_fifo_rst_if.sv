`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// axis_fifo_rst_if: drives both FIFO resets
// -----------------------------------------------------------------------------
// Drives both resets of the FIFO. tb_top uses it for the power-on reset;
// tests get it from the config db ("rst_vif") to reset in the middle of
// traffic.
//
// pulse(): both resets go low together right away (asynchronous assert),
// stay low for s_cycles / m_cycles edges of their own clock, then each is
// released synchronously to its own clock. Returns once both are high.
// -----------------------------------------------------------------------------

interface axis_fifo_rst_if (
    input logic s_aclk,
    input logic m_aclk
);

    logic s_aresetn = 1'b0;
    logic m_aresetn = 1'b0;

    task automatic pulse(int unsigned s_cycles = 4, int unsigned m_cycles = 4);
        s_aresetn = 1'b0;
        m_aresetn = 1'b0;
        fork
            repeat (s_cycles) @(posedge s_aclk);
            repeat (m_cycles) @(posedge m_aclk);
        join
        fork
            @(posedge s_aclk) s_aresetn <= 1'b1;
            @(posedge m_aclk) m_aresetn <= 1'b1;
        join
    endtask

endinterface
