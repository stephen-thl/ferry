// -----------------------------------------------------------------------------
// scoreboard: data and flag checks against a C / SV reference model
// -----------------------------------------------------------------------------
// Checks the FIFO against a reference model fed by the two monitors.
//
// Reference model, chosen with +REF_MODEL=<c|sv|both> (default c):
//   c    : C golden model (hvl/dpi/fifo_model.c) called through DPI-C
//   sv   : SystemVerilog queue
//   both : both models are updated; every read is checked against the C
//          model and the two models must agree (cross-check)
//
// Data : every accepted write is pushed, every accepted read pops the model
//        and must match rdata. A write while the model is full or a read
//        while it is empty is an error.
// Flags: checked on each falling edge of the flag's own clock against the
//        model count:
//          wfull        : count == DEPTH
//          almost_full  : count >= ALMOST_FULL_LEVEL  (3/4 DEPTH)
//          rempty       : count == 0
//          almost_empty : count <= ALMOST_EMPTY_LEVEL (1/4 DEPTH)
//        A flag must be set whenever its condition holds (it sets on the
//        same edge). It may also be set when the condition would hold
//        without the other side's accesses of the last MAX_FLAG_LAG edges:
//        each side sees the other side's pointer late (Cummings sec 5.4:
//        2-flop synchronizer, then the flag register), so e.g. a read side
//        under continuous writes keeps seeing the count a few writes low.
// Reset: either reset clears the model and drops queued transactions.
// -----------------------------------------------------------------------------

class scoreboard #(
    parameter DATASIZE     = 8,
    parameter DEPTH        = 16,
    parameter MAX_FLAG_LAG = 3    // edges: 2 synchronizer flops + 1 flag register
);

    // same thresholds as hdl/wptr_full.sv and hdl/rptr_empty.sv
    localparam int ALMOST_FULL_LEVEL  = (DEPTH * 3) / 4;
    localparam int ALMOST_EMPTY_LEVEL = DEPTH / 4;

    mailbox #(wr_transaction) wr_txn_mail;
    mailbox #(rd_transaction) rd_txn_mail;

    virtual wr_if wr_vif;
    virtual rd_if rd_vif;

    // reference model selection
    bit use_c;    // C model through DPI-C
    bit use_sv;   // SV queue

    logic [DATASIZE-1:0] ref_q[$];
    semaphore ref_q_lock;

    int err_cnt;
    int n_reads;

    // accesses applied to the model since the start, for the flag checks
    int unsigned n_pushed;
    int unsigned n_popped;

    function new(
        mailbox #(wr_transaction) wr_txn_mail,
        mailbox #(rd_transaction) rd_txn_mail,
        virtual wr_if wr_vif,
        virtual rd_if rd_vif
    );
        string ref_model;

        this.wr_txn_mail = wr_txn_mail;
        this.rd_txn_mail = rd_txn_mail;
        this.wr_vif      = wr_vif;
        this.rd_vif      = rd_vif;
        this.err_cnt     = 0;
        this.n_reads     = 0;

        ref_q_lock = new(1);

        if (!$value$plusargs("REF_MODEL=%s", ref_model)) begin
            ref_model = "c";
        end
        case (ref_model)
            "c"    : begin use_c = 1; use_sv = 0; end
            "sv"   : begin use_c = 0; use_sv = 1; end
            "both" : begin use_c = 1; use_sv = 1; end
            default: $fatal(1, "[   SCB] +REF_MODEL=%s, expected c, sv or both", ref_model);
        endcase
        $display("[   SCB] reference model: %s", ref_model);

        model_reset();
    endfunction

    // -------------------------------------------------------------------------
    // Reference model: the C model when it is used, else the SV queue
    // -------------------------------------------------------------------------
    function void model_reset();
        if (use_c)  fifo_model_pkg::fifo_model_reset();
        if (use_sv) ref_q.delete();
    endfunction

    function int model_count();
        return use_c ? fifo_model_pkg::fifo_model_count() : ref_q.size();
    endfunction

    function bit model_full();
        return use_c ? (fifo_model_pkg::fifo_model_is_full() != 0) : (ref_q.size() == DEPTH);
    endfunction

    function bit model_empty();
        return use_c ? (fifo_model_pkg::fifo_model_is_empty() != 0) : (ref_q.size() == 0);
    endfunction

    function void model_push(logic [DATASIZE-1:0] data);
        n_pushed++;
        if (use_c)  fifo_model_pkg::fifo_model_push(int'(data));
        if (use_sv) ref_q.push_back(data);
    endfunction

    function logic [DATASIZE-1:0] model_pop();
        logic [DATASIZE-1:0] c_data, sv_data;
        n_popped++;
        if (use_c)  c_data  = fifo_model_pkg::fifo_model_pop();
        if (use_sv) sv_data = ref_q.pop_front();
        if (use_c && use_sv && c_data !== sv_data) begin
            $error("[   SCB] Model cross-check failed: C=%02h SV=%02h", c_data, sv_data);
            err_cnt++;
        end
        return use_c ? c_data : sv_data;
    endfunction

    // -------------------------------------------------------------------------
    // Main loop: write / read transactions, reset handling and the write /
    // read flag checks run in parallel
    // -------------------------------------------------------------------------
    task run();
        fork
            // Write transactions
            forever begin
                wr_transaction wr_txn;
                wr_txn_mail.get(wr_txn);
                ref_q_lock.get(1);
                if (wr_vif.wrst_n && rd_vif.rrst_n) begin
                    if (model_full()) begin
                        $error("[   SCB] Write accepted while the model is full: %02h", wr_txn.wdata);
                        err_cnt++;
                    end
                    else begin
                        model_push(wr_txn.wdata);
                    end
                end
                ref_q_lock.put(1);
            end

            // Read transactions
            forever begin
                rd_transaction rd_txn;
                logic [DATASIZE-1:0] expected;
                rd_txn_mail.get(rd_txn);
                ref_q_lock.get(1);
                if (wr_vif.wrst_n && rd_vif.rrst_n) begin
                    if (model_empty()) begin
                        $error("[   SCB] Unexpected read: reference FIFO empty");
                        err_cnt++;
                    end
                    else begin
                        expected = model_pop();
                        n_reads++;
                        if (rd_txn.rdata !== expected) begin
                            $error("[   SCB] Data mismatch! Expected=%02h Actual=%02h",
                                   expected, rd_txn.rdata);
                            err_cnt++;
                        end
                        else begin
                            $display("[   SCB] Data match: %02h", rd_txn.rdata);
                        end
                    end
                end
                ref_q_lock.put(1);
            end

            // Reset handling
            forever begin
                wr_transaction wr_flush;
                rd_transaction rd_flush;
                @(negedge wr_vif.wrst_n or negedge rd_vif.rrst_n);
                ref_q_lock.get(1);
                model_reset();
                while (wr_txn_mail.try_get(wr_flush));
                while (rd_txn_mail.try_get(rd_flush));
                $display("[   SCB] Reset detected, reference FIFO cleared");
                ref_q_lock.put(1);
            end

            check_write_flags();
            check_read_flags();
        join
    endtask

    // -------------------------------------------------------------------------
    // Flag checks, on the falling edge after the DUT flags and the model have
    // both updated
    // -------------------------------------------------------------------------

    // One flag. must_set: its condition holds now. may_set: it would hold
    // without the other side's recent accesses.
    function void check_flag(string name, bit must_set, bit may_set, bit dut_flag);
        if (must_set && !dut_flag) begin
            $error("[   SCB] %s is low, model count = %0d", name, model_count());
            err_cnt++;
        end
        else if (!may_set && dut_flag) begin
            $error("[   SCB] %s is high, model count = %0d", name, model_count());
            err_cnt++;
        end
    endfunction

    task check_write_flags();
        int unsigned popped_hist[$];   // n_popped at the last MAX_FLAG_LAG wclk edges
        int count, recent_reads;
        forever begin
            @(negedge wr_vif.wclk);
            if (!wr_vif.wrst_n || !rd_vif.rrst_n) begin
                popped_hist.delete();
                continue;
            end
            popped_hist.push_back(n_popped);
            if (popped_hist.size() > MAX_FLAG_LAG + 1) void'(popped_hist.pop_front());
            recent_reads = n_popped - popped_hist[0];
            count        = model_count();
            check_flag("wfull", count == DEPTH, count + recent_reads >= DEPTH, wr_vif.wfull);
            check_flag("almost_full", count >= ALMOST_FULL_LEVEL,
                       count + recent_reads >= ALMOST_FULL_LEVEL, wr_vif.almost_full);
        end
    endtask

    task check_read_flags();
        int unsigned pushed_hist[$];   // n_pushed at the last MAX_FLAG_LAG rclk edges
        int count, recent_writes;
        forever begin
            @(negedge rd_vif.rclk);
            if (!wr_vif.wrst_n || !rd_vif.rrst_n) begin
                pushed_hist.delete();
                continue;
            end
            pushed_hist.push_back(n_pushed);
            if (pushed_hist.size() > MAX_FLAG_LAG + 1) void'(pushed_hist.pop_front());
            recent_writes = n_pushed - pushed_hist[0];
            count         = model_count();
            check_flag("rempty", count == 0, count - recent_writes <= 0, rd_vif.rempty);
            check_flag("almost_empty", count <= ALMOST_EMPTY_LEVEL,
                       count - recent_writes <= ALMOST_EMPTY_LEVEL, rd_vif.almost_empty);
        end
    endtask

    function void report();
        $display("[   SCB] %0d reads checked, %0d scoreboard errors", n_reads, err_cnt);
    endfunction

endclass
