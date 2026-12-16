// -----------------------------------------------------------------------------
// axis_item: one AXI4-Stream beat
// -----------------------------------------------------------------------------
// One AXI4-Stream beat: the payload that crosses the channel, nothing else.
// Source timing lives in axis_source_cfg.
//
// Two beats are equal when every field matches. Sideband fields the DUT
// does not carry are still randomized; the scoreboard replaces them with
// their AXI4-Stream defaults before the compare.
// -----------------------------------------------------------------------------

class axis_item extends uvm_sequence_item;

    `uvm_object_utils(axis_item)

    rand bit [DATA_W-1:0] tdata;
    rand bit              tlast;
    rand bit [KEEP_W-1:0] tkeep;
    rand bit [KEEP_W-1:0] tstrb;
    rand bit [USER_W-1:0] tuser;
    rand bit [ID_W-1:0]   tid;
    rand bit [DEST_W-1:0] tdest;

    function new(string name = "axis_item");
        super.new(name);
    endfunction

    function bit do_compare(uvm_object rhs, uvm_comparer comparer);
        axis_item rhs_;
        if (!$cast(rhs_, rhs)) return 0;
        // compare_field records each miscompare by name in the comparer
        do_compare  = super.do_compare(rhs, comparer);
        do_compare &= comparer.compare_field("tdata", tdata, rhs_.tdata, DATA_W);
        do_compare &= comparer.compare_field("tlast", tlast, rhs_.tlast, 1);
        do_compare &= comparer.compare_field("tkeep", tkeep, rhs_.tkeep, KEEP_W);
        do_compare &= comparer.compare_field("tstrb", tstrb, rhs_.tstrb, KEEP_W);
        do_compare &= comparer.compare_field("tuser", tuser, rhs_.tuser, USER_W);
        do_compare &= comparer.compare_field("tid",   tid,   rhs_.tid,   ID_W);
        do_compare &= comparer.compare_field("tdest", tdest, rhs_.tdest, DEST_W);
    endfunction

    function void do_print(uvm_printer printer);
        super.do_print(printer);
        printer.print_field("tdata", tdata, DATA_W, UVM_HEX);
        printer.print_field("tlast", tlast, 1,      UVM_BIN);
        printer.print_field("tkeep", tkeep, KEEP_W, UVM_HEX);
        printer.print_field("tstrb", tstrb, KEEP_W, UVM_HEX);
        printer.print_field("tuser", tuser, USER_W, UVM_HEX);
        printer.print_field("tid",   tid,   ID_W,   UVM_HEX);
        printer.print_field("tdest", tdest, DEST_W, UVM_HEX);
    endfunction

    // one line for log messages; sideband only when the DUT carries it
    function string convert2string();
        string s;
        s = $sformatf("tdata=%0h tlast=%0b", tdata, tlast);
        if (KEEP_EN) s = {s, $sformatf(" tkeep=%0h", tkeep)};
        if (STRB_EN) s = {s, $sformatf(" tstrb=%0h", tstrb)};
        if (USER_EN) s = {s, $sformatf(" tuser=%0h", tuser)};
        if (ID_EN)   s = {s, $sformatf(" tid=%0h",   tid)};
        if (DEST_EN) s = {s, $sformatf(" tdest=%0h", tdest)};
        return s;
    endfunction

endclass
