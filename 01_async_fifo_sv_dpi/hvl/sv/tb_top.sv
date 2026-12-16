`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// tb_top: directed tests, scoreboard checks data and flags
// -----------------------------------------------------------------------------
// Directed tests for the async FIFO. The tests only drive stimulus; data
// and all four flags are checked by the scoreboard. Flags during and right
// after reset are checked here, because the scoreboard skips reset.
// -----------------------------------------------------------------------------

module tb_top;

    // -------------------------------------------------------------------------
    // Parameters
    // -------------------------------------------------------------------------
    parameter DATASIZE   = 8;
    parameter ADDRSIZE   = 4;
    parameter FIFO_DEPTH = 1 << ADDRSIZE;

    parameter WCLK_PERIOD = 10ns;  // 100 MHz
    parameter RCLK_PERIOD = 15ns;  // ~67 MHz

    // -------------------------------------------------------------------------
    // Signals
    // -------------------------------------------------------------------------
    logic                wclk, winc;
    logic                rclk, rinc;
    logic [DATASIZE-1:0] wdata;

    // Resets start high so the first reset is a real falling edge (on a
    // 2-state simulator such as Verilator a 0 -> 0 change is no negedge).
    logic wrst_n = 1'b1;
    logic rrst_n = 1'b1;

    int err_cnt;

    // -------------------------------------------------------------------------
    // Interfaces and DUT
    // -------------------------------------------------------------------------
    wr_if #(.DATASIZE(DATASIZE)) wr_if_inst (.wclk(wclk), .wrst_n(wrst_n));
    rd_if #(.DATASIZE(DATASIZE)) rd_if_inst (.rclk(rclk), .rrst_n(rrst_n));

    fifo #(
        .DATASIZE (DATASIZE),
        .ADDRSIZE (ADDRSIZE)
    ) u_fifo (
        .wclk         (wclk),
        .wrst_n       (wrst_n),
        .winc         (wr_if_inst.winc),
        .wdata        (wr_if_inst.wdata),
        .wfull        (wr_if_inst.wfull),
        .almost_full  (wr_if_inst.almost_full),

        .rclk         (rclk),
        .rrst_n       (rrst_n),
        .rinc         (rd_if_inst.rinc),
        .rdata        (rd_if_inst.rdata),
        .rempty       (rd_if_inst.rempty),
        .almost_empty (rd_if_inst.almost_empty)
    );

    assign wr_if_inst.winc  = winc;
    assign wr_if_inst.wdata = wdata;
    assign rd_if_inst.rinc  = rinc;

    // -------------------------------------------------------------------------
    // Testbench components: monitors -> mailboxes -> scoreboard
    // -------------------------------------------------------------------------
    mailbox #(wr_transaction) wr_txn_mail;
    mailbox #(rd_transaction) rd_txn_mail;

    wr_monitor wr_mon;
    rd_monitor rd_mon;

    scoreboard #(.DATASIZE(DATASIZE), .DEPTH(FIFO_DEPTH)) sb;

    initial begin
        wr_txn_mail = new();
        rd_txn_mail = new();
        wr_mon      = new(wr_if_inst, wr_txn_mail);
        rd_mon      = new(rd_if_inst, rd_txn_mail);
        sb          = new(wr_txn_mail, rd_txn_mail, wr_if_inst, rd_if_inst);

        fork
            wr_mon.run();
            rd_mon.run();
            sb.run();
        join
    end

    // -------------------------------------------------------------------------
    // Clocks
    // -------------------------------------------------------------------------
    initial begin
        wclk = 0;
        forever #(WCLK_PERIOD/2) wclk = ~wclk;
    end

    initial begin
        rclk = 0;
        forever #(RCLK_PERIOD/2) rclk = ~rclk;
    end

    // -------------------------------------------------------------------------
    // Waveform: FSDB with +define+FSDB (VCS + Verdi), VCD with +define+VCD
    // (Verilator + Surfer). +NO_WAVE skips the dump; +WAVEFILE=<name> sets the
    // file (default tb.fsdb / tb.vcd).
    // -------------------------------------------------------------------------
    initial begin
        string wavefile;
        if (!$test$plusargs("NO_WAVE")) begin
`ifdef FSDB
            if (!$value$plusargs("WAVEFILE=%s", wavefile)) begin
                wavefile = "tb.fsdb";
            end
            $fsdbDumpfile(wavefile);
            $fsdbDumpvars(0, tb_top, "+all");
`elsif VCD
            if (!$value$plusargs("WAVEFILE=%s", wavefile)) begin
                wavefile = "tb.vcd";
            end
            $dumpfile(wavefile);
            $dumpvars(0, tb_top);
`endif
        end
    end

    // -------------------------------------------------------------------------
    // Main test
    // -------------------------------------------------------------------------
    initial begin
        err_cnt = 0;

        $display("************************");
        $display("    Async FIFO Test    ");
        $display("************************");
        $display("FIFO_DEPTH = %0d, DATASIZE = %0d", FIFO_DEPTH, DATASIZE);

        reset_fifo();  test_filling_empty_fifo();
        reset_fifo();  test_emptying_full_fifo();
        reset_fifo();  test_simultaneous_write_read();
        reset_fifo();  test_write_then_read();
        reset_fifo();  test_write_when_full();
        reset_fifo();  test_read_when_empty();
        reset_fifo();  test_reset_during_traffic();
        reset_fifo();

        sb.report();

        $display("");
        $display("************************");
        if (err_cnt == 0 && sb.err_cnt == 0) begin
            $display("       TEST PASSED      ");
        end
        else begin
            $display("       TEST FAILED      ");
            $display("       ERROR = %0d      ", err_cnt + sb.err_cnt);
        end
        $display("************************");

        $finish;
    end

    // -------------------------------------------------------------------------
    // Helper tasks
    // -------------------------------------------------------------------------

    // Assert both resets, then release them
    task automatic reset_fifo();
        winc   = 1'b0;
        rinc   = 1'b0;
        wdata  = '0;
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        repeat (2) @(posedge wclk);
        repeat (2) @(posedge rclk);

        wrst_n = 1'b1;
        rrst_n = 1'b1;
        repeat (2) @(posedge wclk);
        repeat (2) @(posedge rclk);
    endtask

    // One write, skipped while full
    task automatic write_fifo(input logic [DATASIZE-1:0] data);
        @(negedge wclk);
        if (!wr_if_inst.wfull) begin
            wdata = data;
            winc  = 1'b1;
            @(posedge wclk);
            @(negedge wclk);
            winc  = 1'b0;
        end
    endtask

    // One read, skipped while empty
    task automatic read_fifo();
        @(negedge rclk);
        if (!rd_if_inst.rempty) begin
            rinc = 1'b1;
            @(posedge rclk);
            @(negedge rclk);
            rinc = 1'b0;
        end
    endtask

    // Write n words (data counts up from 0), waiting while full
    task automatic write_stream(int n);
        int count = 0;
        while (count < n) begin
            @(negedge wclk);
            if (!wr_if_inst.wfull) begin
                wdata = count;
                winc  = 1'b1;
                @(posedge wclk);
                count++;
                @(negedge wclk);
            end
            winc = 1'b0;
        end
    endtask

    // Read n words, waiting while empty
    task automatic read_stream(int n);
        int count = 0;
        while (count < n) begin
            @(negedge rclk);
            if (!rd_if_inst.rempty) begin
                rinc = 1'b1;
                @(posedge rclk);
                count++;
                @(negedge rclk);
            end
            rinc = 1'b0;
        end
    endtask

    // -------------------------------------------------------------------------
    // Test 1: fill from empty (EMPTY -> ALMOST FULL at 12 -> FULL at 16)
    // -------------------------------------------------------------------------
    task automatic test_filling_empty_fifo();
        $display("\n===== TEST 1 : FIFO EMPTY AND FILLED =====");
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            write_fifo($random);
        end
        $display("[    TB] %0d writes done, FIFO full", FIFO_DEPTH);
    endtask

    // -------------------------------------------------------------------------
    // Test 2: fill, then drain (FULL -> ALMOST EMPTY at 4 -> EMPTY)
    // -------------------------------------------------------------------------
    task automatic test_emptying_full_fifo();
        $display("\n===== TEST 2 : FIFO FULL AND EMPTIED =====");
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            write_fifo($random);
        end

        repeat (3) @(posedge rclk);  // write pointer reaches the read side

        for (int i = 0; i < FIFO_DEPTH; i++) begin
            read_fifo();
        end
        $display("[    TB] %0d reads done, FIFO empty", FIFO_DEPTH);
    endtask

    // -------------------------------------------------------------------------
    // Test 3: simultaneous write (10 ns) and read (15 ns) of 4 * DEPTH words
    // -------------------------------------------------------------------------
    task automatic test_simultaneous_write_read();
        $display("\n===== TEST 3 : SIMULTANEOUS WRITE AND READ =====");
        fork
            write_stream(FIFO_DEPTH * 4);
            read_stream(FIFO_DEPTH * 4);
        join
    endtask

    // -------------------------------------------------------------------------
    // Test 4: write N then read N, for N = 1 .. DEPTH
    // -------------------------------------------------------------------------
    task automatic test_write_then_read();
        $display("\n===== TEST 4 : WRITE THEN READ =====");
        for (int n = 1; n <= FIFO_DEPTH; n++) begin
            reset_fifo();
            $display("[    TB] Testing N = %0d", n);

            for (int i = 0; i < n; i++) begin
                write_fifo($random);
            end
            repeat (3) @(posedge rclk);

            for (int i = 0; i < n; i++) begin
                read_fifo();
            end
            repeat (3) @(posedge rclk);  // let empty settle
        end
    endtask

    // -------------------------------------------------------------------------
    // Test 5: a write while full must be rejected (the scoreboard checks
    // that the extra word never comes out)
    // -------------------------------------------------------------------------
    task automatic test_write_when_full();
        $display("\n===== TEST 5 : WRITE WHEN FULL =====");
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            write_fifo($random);
        end
        wait (wr_if_inst.wfull);

        $display("[    TB] FIFO is FULL, attempting one extra write");
        @(negedge wclk);
        wdata = $random;
        winc  = 1'b1;
        @(posedge wclk);             // DUT sees winc with wfull high
        @(negedge wclk);
        winc  = 1'b0;

        repeat (3) @(posedge rclk);
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            read_fifo();
        end
        $display("[    TB] FIFO drained after the rejected write");
    endtask

    // -------------------------------------------------------------------------
    // Test 6: a read while empty must be rejected (the scoreboard reports
    // any read it did not expect)
    // -------------------------------------------------------------------------
    task automatic test_read_when_empty();
        $display("\n===== TEST 6 : READ WHEN EMPTY =====");
        wait (rd_if_inst.rempty);

        $display("[    TB] FIFO is EMPTY, attempting one extra read");
        @(negedge rclk);
        rinc = 1'b1;
        @(posedge rclk);             // DUT sees rinc with rempty high
        @(negedge rclk);
        rinc = 1'b0;

        for (int i = 0; i < FIFO_DEPTH; i++) begin
            write_fifo($random);
        end
        $display("[    TB] FIFO refilled after the rejected read");
    endtask

    // -------------------------------------------------------------------------
    // Test 7: reset during traffic; afterwards empty is set and full /
    // almost_full are clear
    // -------------------------------------------------------------------------
    task automatic test_reset_during_traffic();
        $display("\n===== TEST 7 : RESET DURING TRAFFIC =====");

        fork
            write_stream(32'h7fff_ffff);   // traffic until the reset below
            read_stream(32'h7fff_ffff);
            begin
                repeat ($urandom_range(10, 20)) @(posedge wclk);
                $display("[    TB] Asserting reset during traffic");
                wrst_n = 1'b0;
                rrst_n = 1'b0;
            end
        join_any
        disable fork;                      // stop the traffic

        winc = 1'b0;
        rinc = 1'b0;
        repeat (2) @(posedge wclk);
        repeat (2) @(posedge rclk);

        wrst_n = 1'b1;
        rrst_n = 1'b1;
        repeat (2) @(posedge wclk);
        repeat (2) @(posedge rclk);
        $display("[    TB] Reset during traffic complete");

        if (!rd_if_inst.rempty) begin
            $error("[    TB] EMPTY should be asserted after reset");
            err_cnt++;
        end
        if (wr_if_inst.wfull) begin
            $error("[    TB] FULL should be deasserted after reset");
            err_cnt++;
        end
        if (wr_if_inst.almost_full) begin
            $error("[    TB] ALMOST_FULL should be deasserted after reset");
            err_cnt++;
        end
    endtask

    // -------------------------------------------------------------------------
    // Flags during reset
    // -------------------------------------------------------------------------
    a_wflags_reset: assert property (
        @(posedge wclk) !wrst_n |-> (!wr_if_inst.wfull && !wr_if_inst.almost_full)
    ) else begin
        $error("[ASSERT] Write flags incorrect during reset");
        err_cnt++;
    end

    a_rflags_reset: assert property (
        @(posedge rclk) !rrst_n |-> (rd_if_inst.rempty && rd_if_inst.almost_empty)
    ) else begin
        $error("[ASSERT] Read flags incorrect during reset");
        err_cnt++;
    end

endmodule
