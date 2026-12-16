// -----------------------------------------------------------------------------
// axis_monitor: AXI4-Stream monitor (beats and resets)
// -----------------------------------------------------------------------------
// Publishes every completed transfer (tvalid && tready on a rising edge,
// out of reset) on ap, and the first rising edge of each reset on rst_ap.
// Both come from the same clocked loop, so a subscriber sees beats and
// resets in the order they happened on this channel. Used by both agents;
// it never drives anything.
// -----------------------------------------------------------------------------

class axis_monitor extends uvm_monitor;

    `uvm_component_utils(axis_monitor)

    virtual axis_if                vif;   // set by the agent
    uvm_analysis_port #(axis_item) ap;
    uvm_analysis_port #(bit)       rst_ap;

    int unsigned n_beats;
    int unsigned n_packets;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        ap     = new("ap", this);
        rst_ap = new("rst_ap", this);
    endfunction

    task run_phase(uvm_phase phase);
        bit in_reset = 0;
        forever begin
            @(posedge vif.aclk);
            if (!vif.aresetn) begin
                if (!in_reset) rst_ap.write(1'b1);
                in_reset = 1;
                continue;
            end
            in_reset = 0;
            if (vif.handshake()) begin
                axis_item it = axis_item::type_id::create("it");
                it.tdata = vif.tdata;
                it.tlast = vif.tlast;
                it.tkeep = vif.tkeep;
                it.tstrb = vif.tstrb;
                it.tuser = vif.tuser;
                it.tid   = vif.tid;
                it.tdest = vif.tdest;

                n_beats++;
                if (it.tlast) n_packets++;

                `uvm_info("MON", it.convert2string(), UVM_HIGH)
                if ($test$plusargs("PRINT_ITEM")) it.print();
                ap.write(it);
            end
        end
    endtask

    function void report_phase(uvm_phase phase);
        `uvm_info("MON", $sformatf("%0d beats, %0d packets", n_beats, n_packets), UVM_LOW)
    endfunction

endclass
