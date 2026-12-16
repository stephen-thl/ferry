// -----------------------------------------------------------------------------
// axis_source_driver: AXI4-Stream source driver (tvalid + payload)
// -----------------------------------------------------------------------------
// Takes beats from the sequencer and drives tvalid + payload:
//   - before each beat, idles for a gap drawn from cfg.idle_pct / max_idle
//   - holds tvalid and the payload until the edge where tready is high
//   - back-to-back beats keep tvalid high (no bubble)
// Reset drops the whole packet it cuts: a packet is never resumed after a
// reset, so the sink never sees the tail of a packet whose head was lost.
//   - aresetn falls while a beat is pending (in its gap or waiting for
//     tready): the beat never handshakes, tvalid drops
//   - every later beat of that packet, up to and including its tlast, is
//     completed without being driven
//   - the next packet waits for the release and is sent from its first beat
// Dropped items are still item_done()'d, so the sequence never stalls.
// Outputs change with nonblocking assignments right after a rising edge.
// -----------------------------------------------------------------------------

class axis_source_driver extends uvm_driver #(axis_item);

    `uvm_component_utils(axis_source_driver)

    axis_source_cfg cfg;   // set by the agent
    virtual axis_if vif;

    int unsigned n_beats_dropped;

    protected bit          in_packet;      // a beat went out, its packet's tlast not yet
    protected bit          discard;        // drop beats up to the next tlast
    protected int unsigned n_resets;       // counted by watch_reset()
    protected int unsigned n_resets_seen;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        deassert_valid();
        fork
            watch_reset();
        join_none
        forever begin
            seq_item_port.get_next_item(req);

            // a reset that came between two beats of a packet cuts it too
            if (n_resets != n_resets_seen) begin
                n_resets_seen = n_resets;
                if (in_packet) discard = 1;
                in_packet = 0;
            end

            if (discard) begin
                drop(req);
                seq_item_port.item_done();
                continue;
            end

            if (!vif.aresetn) begin
                deassert_valid();
                @(posedge vif.aclk iff vif.aresetn);
            end

            fork
                drive_beat(req);
                @(negedge vif.aresetn);
            join_any
            disable fork;

            if (!vif.aresetn) begin
                deassert_valid();
                in_packet = 0;
                discard   = 1;
                drop(req);
            end
            else begin
                in_packet = !req.tlast;
            end

            seq_item_port.item_done();
        end
    endtask

    protected task watch_reset();
        forever @(negedge vif.aresetn) n_resets++;
    endtask

    protected function void drop(axis_item it);
        n_beats_dropped++;
        if (it.tlast) discard = 0;
        `uvm_info("DRV", $sformatf("reset: beat dropped (%s)", it.convert2string()), UVM_HIGH)
    endfunction

    task drive_beat(axis_item it);
        // a plain roll against idle_pct, not a dist constraint (dist
        // weights are ignored by Verilator 5.054)
        if ($urandom_range(0, 99) < cfg.idle_pct) begin
            deassert_valid();
            repeat ($urandom_range(1, cfg.max_idle)) @(posedge vif.aclk);
        end

        vif.tvalid <= 1'b1;
        vif.tdata  <= it.tdata;
        vif.tlast  <= it.tlast;
        vif.tkeep  <= it.tkeep;
        vif.tstrb  <= it.tstrb;
        vif.tuser  <= it.tuser;
        vif.tid    <= it.tid;
        vif.tdest  <= it.tdest;

        do @(posedge vif.aclk); while (!vif.tready);

        // the next beat raises tvalid again in the same time step when it
        // has no gap
        deassert_valid();
    endtask

    // payload is don't-care while tvalid is low, so it is left as is
    function void deassert_valid();
        vif.tvalid <= 1'b0;
    endfunction

endclass
