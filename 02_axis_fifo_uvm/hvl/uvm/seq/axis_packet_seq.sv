// -----------------------------------------------------------------------------
// axis_packet_seq: random-length packet sequence
// -----------------------------------------------------------------------------
// n_packets packets of a random length in [min_len, max_len]; the last
// beat of each has tlast = 1. Source gaps are not the sequence's business:
// the driver draws them from axis_source_cfg.
//
// incr_data = 1 replaces tdata with a counter that starts at 0 in every
// sequence, which is easier to read in waveforms.
// -----------------------------------------------------------------------------

class axis_packet_seq extends uvm_sequence #(axis_item);

    `uvm_object_utils(axis_packet_seq)

    rand int unsigned n_packets;
    rand int unsigned min_len;
    rand int unsigned max_len;
    bit               incr_data = 0;

    constraint c_legal {
        n_packets inside {[1:100]};
        min_len   >= 1;
        min_len   <= max_len;
        max_len   <= 4 * DEPTH;
    }

    int unsigned n_beats_sent;

    function new(string name = "axis_packet_seq");
        super.new(name);
    endfunction

    task body();
        int unsigned len;

        `uvm_info("SEQ", $sformatf("%0d packets, %0d..%0d beats", n_packets, min_len, max_len), UVM_MEDIUM)

        for (int unsigned p = 0; p < n_packets; p++) begin
            if (!std::randomize(len) with { len inside {[min_len:max_len]}; }) begin
                `uvm_fatal("SEQ", "packet length randomize() failed")
            end

            for (int unsigned b = 0; b < len; b++) begin
                axis_item it = axis_item::type_id::create("it");
                start_item(it);
                if (!it.randomize() with { tlast == (b == len - 1); }) begin
                    `uvm_fatal("SEQ", "item randomize() failed")
                end
                if (incr_data) it.tdata = n_beats_sent[DATA_W-1:0];
                finish_item(it);
                n_beats_sent++;
            end
        end
    endtask

endclass
