// -----------------------------------------------------------------------------
// axis_sink_driver: AXI4-Stream sink driver (tready)
// -----------------------------------------------------------------------------
// Sink side: drives tready on every rising edge from cfg.ready_pct /
// cfg.max_stall. It takes no sequence items, so it is a plain component
// rather than a uvm_driver; a test changes the backpressure through the
// cfg while it runs. tready is held low during reset.
// -----------------------------------------------------------------------------

class axis_sink_driver extends uvm_component;

    `uvm_component_utils(axis_sink_driver)

    axis_sink_cfg   cfg;   // set by the agent
    virtual axis_if vif;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        int unsigned stall = 0;
        bit          rdy;

        vif.tready <= 1'b0;
        forever begin
            @(posedge vif.aclk);
            if (!vif.aresetn) begin
                stall = 0;
                vif.tready <= 1'b0;
            end
            else begin
                rdy = ($urandom_range(0, 99) < cfg.ready_pct);
                if (cfg.max_stall != 0 && stall >= cfg.max_stall) rdy = 1'b1;
                stall = rdy ? 0 : stall + 1;
                vif.tready <= rdy;
            end
        end
    endtask

endclass
