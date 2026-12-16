// -----------------------------------------------------------------------------
// axis_source_agent: AXI4-Stream source agent
// -----------------------------------------------------------------------------
// Drives tvalid + payload: monitor, plus sequencer and driver when active.
// The cfg comes from the config db as "cfg".
// -----------------------------------------------------------------------------

typedef uvm_sequencer #(axis_item) axis_sequencer;

class axis_source_agent extends uvm_agent;

    `uvm_component_utils(axis_source_agent)

    axis_source_cfg    cfg;
    axis_monitor       mon;
    axis_sequencer     sqr;
    axis_source_driver drv;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(axis_source_cfg)::get(this, "", "cfg", cfg)) begin
            `uvm_fatal("NOCFG", "axis_source_cfg not set for the agent")
        end
        if (cfg.vif == null) begin
            `uvm_fatal("NOVIF", "axis_source_cfg.vif is null")
        end
        cfg.check();

        mon     = axis_monitor::type_id::create("mon", this);
        mon.vif = cfg.vif;
        if (cfg.is_active == UVM_ACTIVE) begin
            sqr     = axis_sequencer::type_id::create("sqr", this);
            drv     = axis_source_driver::type_id::create("drv", this);
            drv.cfg = cfg;
            drv.vif = cfg.vif;
        end
    endfunction

    function void connect_phase(uvm_phase phase);
        if (cfg.is_active == UVM_ACTIVE) begin
            drv.seq_item_port.connect(sqr.seq_item_export);
        end
    endfunction

endclass
