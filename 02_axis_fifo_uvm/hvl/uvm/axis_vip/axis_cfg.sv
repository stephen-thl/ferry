// -----------------------------------------------------------------------------
// axis_agent_cfg: source / sink agent configurations
// -----------------------------------------------------------------------------
// Agent configurations. Source and sink share only the channel and the
// active/passive switch; each role adds its own timing knobs. The knobs
// are read by the drivers on every beat / cycle, so a test may change
// them while traffic runs.
// -----------------------------------------------------------------------------

class axis_agent_cfg extends uvm_object;

    `uvm_object_utils(axis_agent_cfg)

    virtual axis_if         vif;
    uvm_active_passive_enum is_active = UVM_ACTIVE;

    function new(string name = "axis_agent_cfg");
        super.new(name);
    endfunction

endclass

class axis_source_cfg extends axis_agent_cfg;

    `uvm_object_utils(axis_source_cfg)

    // before a beat: idle (tvalid low) for 1..max_idle cycles with
    // probability idle_pct %, otherwise no gap
    int unsigned idle_pct = 0;
    int unsigned max_idle = 3;

    function new(string name = "axis_source_cfg");
        super.new(name);
    endfunction

    function void check();
        if (idle_pct > 100) begin
            `uvm_fatal("CFG", $sformatf("%s: idle_pct %0d > 100", get_name(), idle_pct))
        end
        if (idle_pct > 0 && max_idle == 0) begin
            `uvm_fatal("CFG", $sformatf("%s: idle_pct %0d needs max_idle >= 1", get_name(), idle_pct))
        end
    endfunction

endclass

class axis_sink_cfg extends axis_agent_cfg;

    `uvm_object_utils(axis_sink_cfg)

    // tready high on ready_pct % of the cycles, forced high after
    // max_stall low cycles in a row (0 = no limit)
    int unsigned ready_pct = 100;
    int unsigned max_stall = 0;

    function new(string name = "axis_sink_cfg");
        super.new(name);
    endfunction

    function void check();
        if (ready_pct > 100) begin
            `uvm_fatal("CFG", $sformatf("%s: ready_pct %0d > 100", get_name(), ready_pct))
        end
    endfunction

endclass
