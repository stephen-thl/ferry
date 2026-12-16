// -----------------------------------------------------------------------------
// axis_sink_agent: AXI4-Stream sink agent
// -----------------------------------------------------------------------------
// Drives tready: monitor, plus the sink driver when active.
// The cfg comes from the config db as "cfg".
// -----------------------------------------------------------------------------

class axis_sink_agent extends uvm_agent;

    `uvm_component_utils(axis_sink_agent)

    axis_sink_cfg     cfg;
    axis_monitor      mon;
    axis_sink_driver  drv;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(axis_sink_cfg)::get(this, "", "cfg", cfg)) begin
            `uvm_fatal("NOCFG", "axis_sink_cfg not set for the agent")
        end
        if (cfg.vif == null) begin
            `uvm_fatal("NOVIF", "axis_sink_cfg.vif is null")
        end
        cfg.check();

        mon     = axis_monitor::type_id::create("mon", this);
        mon.vif = cfg.vif;
        if (cfg.is_active == UVM_ACTIVE) begin
            drv     = axis_sink_driver::type_id::create("drv", this);
            drv.cfg = cfg;
            drv.vif = cfg.vif;
        end
    endfunction

endclass
