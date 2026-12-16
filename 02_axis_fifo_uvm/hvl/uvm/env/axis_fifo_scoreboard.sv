// -----------------------------------------------------------------------------
// axis_fifo_scoreboard: end-to-end scoreboard
// -----------------------------------------------------------------------------
// End-to-end check of the FIFO: every beat accepted on the slave port must
// come out of the master port, in order and equal (axis_item::compare) to
// what the reference model predicts.
//
// Reference model: a SystemVerilog queue bounded to DEPTH beats, like the
// DUT. A beat is stored as the DUT must give it back: a sideband field the
// DUT does not carry gets its AXI4-Stream default (tkeep all ones,
// tstrb = tkeep, tuser / tid / tdest zero). A push while the queue is full
// means the DUT accepted a beat it had no room for.
//
// A reset (both sides together) empties the DUT, so it empties the queue
// too. The reset comes from the slave monitor's rst_ap, in order with the
// slave beats, so a beat and a reset on the same edge cannot be applied in
// the wrong order.
//
// Extra checks:
//   - causality: a beat must have been pushed strictly before it is popped
//   - after each reset the first packet out of the master port is recorded
//     (post_reset_pkt_lens); when a test sends fixed-length packets it sets
//     expect_pkt_len and every such packet must have exactly that length,
//     i.e. the source dropped the packet the reset cut and restarted on a
//     packet boundary
// -----------------------------------------------------------------------------

`uvm_analysis_imp_decl(_s)
`uvm_analysis_imp_decl(_m)
`uvm_analysis_imp_decl(_rst)

class axis_fifo_scoreboard extends uvm_scoreboard;

    `uvm_component_utils(axis_fifo_scoreboard)

    uvm_analysis_imp_s #(axis_item, axis_fifo_scoreboard) s_export;   // slave port beats
    uvm_analysis_imp_m #(axis_item, axis_fifo_scoreboard) m_export;   // master port beats
    uvm_analysis_imp_rst #(bit, axis_fifo_scoreboard) rst_export;     // slave port resets

    protected axis_item expected[$];     // beats inside the FIFO, oldest first
    protected time      push_times[$];   // one per entry of expected

    int unsigned n_in;
    int unsigned n_checked;
    int unsigned n_packets_checked;      // tlast beats compared, matching or not

    // first packet out of the master port after each reset
    int unsigned expect_pkt_len = 0;     // 0: length not known, only recorded
    int unsigned post_reset_pkt_lens[$];
    protected bit          after_reset;
    protected int unsigned m_pkt_len;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        s_export   = new("s_export", this);
        m_export   = new("m_export", this);
        rst_export = new("rst_export", this);
    endfunction

    // beats accepted and not yet checked
    function int unsigned pending();
        return expected.size();
    endfunction

    // the beat the DUT must give back for an accepted one
    protected function axis_item predict(axis_item it);
        axis_item p = axis_item::type_id::create("exp");
        p.tdata = it.tdata;
        p.tlast = it.tlast;
        p.tkeep = KEEP_EN ? it.tkeep : '1;
        p.tstrb = STRB_EN ? it.tstrb : p.tkeep;
        p.tuser = USER_EN ? it.tuser : '0;
        p.tid   = ID_EN   ? it.tid   : '0;
        p.tdest = DEST_EN ? it.tdest : '0;
        return p;
    endfunction

    function void write_s(axis_item it);
        n_in++;
        if (expected.size() == DEPTH) begin
            `uvm_error("SCB", $sformatf("overflow: beat %0d accepted while the FIFO already holds %0d beats: %s",
                                        n_in, DEPTH, it.convert2string()))
            return;
        end
        expected.push_back(predict(it));
        push_times.push_back($time);
    endfunction

    function void write_m(axis_item it);
        axis_item exp;
        time      t_push;

        if (expected.size() == 0) begin
            `uvm_error("SCB", $sformatf("unexpected beat, nothing was written: %s", it.convert2string()))
            return;
        end
        exp    = expected.pop_front();
        t_push = push_times.pop_front();

        n_checked++;
        if (t_push >= $time) begin
            `uvm_error("SCB", $sformatf("beat %0d popped at %0t but pushed at %0t", n_checked, $time, t_push))
        end
        if (!it.compare(exp)) begin
            `uvm_error("SCB", $sformatf("beat %0d mismatch\n  expected: %s\n  actual  : %s",
                                        n_checked, exp.convert2string(), it.convert2string()))
        end
        else begin
            `uvm_info("SCB", $sformatf("beat %0d ok: %s", n_checked, it.convert2string()), UVM_HIGH)
        end

        if (it.tlast) n_packets_checked++;
        check_post_reset_packet(it);
    endfunction

    protected function void check_post_reset_packet(axis_item it);
        if (!after_reset) return;
        m_pkt_len++;
        if (!it.tlast) return;
        post_reset_pkt_lens.push_back(m_pkt_len);
        if (expect_pkt_len != 0 && m_pkt_len != expect_pkt_len) begin
            `uvm_error("SCB", $sformatf("first packet after reset has %0d beats, expected a whole packet of %0d",
                                        m_pkt_len, expect_pkt_len))
        end
        else begin
            `uvm_info("SCB", $sformatf("first packet after reset: %0d beats", m_pkt_len), UVM_MEDIUM)
        end
        after_reset = 0;
    endfunction

    function void write_rst(bit r);
        if (pending() != 0) begin
            `uvm_info("SCB", $sformatf("reset: %0d beats in flight dropped", pending()), UVM_MEDIUM)
        end
        expected.delete();
        push_times.delete();
        after_reset = 1;
        m_pkt_len   = 0;
    endfunction

    function void check_phase(uvm_phase phase);
        if (pending() != 0) begin
            `uvm_error("SCB", $sformatf("%0d accepted beats never came out of the FIFO", pending()))
        end
        if (n_checked == 0) begin
            `uvm_warning("SCB", "no beats were checked")
        end
    endfunction

    function void report_phase(uvm_phase phase);
        `uvm_info("SCB", $sformatf("%0d beats in, %0d checked, %0d packets checked",
                                   n_in, n_checked, n_packets_checked), UVM_LOW)
    endfunction

endclass
