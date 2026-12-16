// -----------------------------------------------------------------------------
// axis_fifo_env: UVM environment: two agents and the scoreboard
// -----------------------------------------------------------------------------
// s_agt : source agent on the DUT's slave port (s_aclk)
// m_agt : sink agent on the DUT's master port (m_aclk)
// scb   : end-to-end scoreboard
//
// The test puts both agent cfgs (with their virtual interfaces) in the
// config db as "s_cfg" / "m_cfg".
// -----------------------------------------------------------------------------

class axis_fifo_env extends uvm_env;

    `uvm_component_utils(axis_fifo_env)

    axis_source_cfg      s_cfg;
    axis_sink_cfg        m_cfg;

    axis_source_agent    s_agt;
    axis_sink_agent      m_agt;
    axis_fifo_scoreboard scb;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(axis_source_cfg)::get(this, "", "s_cfg", s_cfg)) begin
            `uvm_fatal("NOCFG", "s_cfg not set for the env")
        end
        if (!uvm_config_db #(axis_sink_cfg)::get(this, "", "m_cfg", m_cfg)) begin
            `uvm_fatal("NOCFG", "m_cfg not set for the env")
        end

        uvm_config_db #(axis_source_cfg)::set(this, "s_agt", "cfg", s_cfg);
        uvm_config_db #(axis_sink_cfg)::set(this, "m_agt", "cfg", m_cfg);

        s_agt = axis_source_agent::type_id::create("s_agt", this);
        m_agt = axis_sink_agent::type_id::create("m_agt", this);
        scb   = axis_fifo_scoreboard::type_id::create("scb", this);
    endfunction

    function void connect_phase(uvm_phase phase);
        s_agt.mon.ap.connect(scb.s_export);
        m_agt.mon.ap.connect(scb.m_export);
        s_agt.mon.rst_ap.connect(scb.rst_export);
    endfunction

endclass
