// -----------------------------------------------------------------------------
// wr_monitor: write monitor, accepted writes -> scoreboard
// -----------------------------------------------------------------------------
// Turns every accepted write into a wr_transaction for the scoreboard.
// -----------------------------------------------------------------------------

class wr_monitor;

    virtual wr_if wr_vif;
    mailbox #(wr_transaction) wr_txn_mail;

    int log_level;

    function new(
        virtual wr_if wr_vif,
        mailbox #(wr_transaction) wr_txn_mail
    );
        this.wr_vif      = wr_vif;
        this.wr_txn_mail = wr_txn_mail;

        if (!$value$plusargs("LOG_LEVEL=%d", log_level)) begin
            log_level = 0;
        end
    endfunction

    task run();
        wr_transaction wr_txn;

        forever begin
            @(posedge wr_vif.wclk);
            if (wr_vif.wrst_n && wr_vif.winc && !wr_vif.wfull) begin
                wr_txn = new();

                wr_txn.winc        = wr_vif.winc;
                wr_txn.wdata       = wr_vif.wdata;
                wr_txn.wfull       = wr_vif.wfull;
                wr_txn.almost_full = wr_vif.almost_full;
                wr_txn.timestamp   = $time;

                wr_txn_mail.put(wr_txn);

                case (log_level)
                    1: begin
                        $display(
                            "[WR_MON] transaction @ %0t",
                            wr_txn.timestamp
                        );
                    end

                    2: begin
                        $display(
                            "[WR_MON] time=%0t wdata=%02h wfull=%0b almost_full=%0b",
                            wr_txn.timestamp,
                            wr_txn.wdata,
                            wr_txn.wfull,
                            wr_txn.almost_full
                        );
                    end
                endcase
            end
        end
    endtask

endclass
