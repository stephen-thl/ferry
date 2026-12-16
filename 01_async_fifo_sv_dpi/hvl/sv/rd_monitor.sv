// -----------------------------------------------------------------------------
// rd_monitor: read monitor, accepted reads -> scoreboard
// -----------------------------------------------------------------------------
// Turns every accepted read into an rd_transaction for the scoreboard.
// -----------------------------------------------------------------------------

class rd_monitor;

    virtual rd_if rd_vif;
    mailbox #(rd_transaction) rd_txn_mail;

    int log_level;

    function new(
        virtual rd_if rd_vif,
        mailbox #(rd_transaction) rd_txn_mail
    );
        this.rd_vif      = rd_vif;
        this.rd_txn_mail = rd_txn_mail;

        if (!$value$plusargs("LOG_LEVEL=%d", log_level)) begin
            log_level = 0;
        end
    endfunction

    task run();
        rd_transaction rd_txn;

        forever begin
            @(posedge rd_vif.rclk);
            if (rd_vif.rrst_n && rd_vif.rinc && !rd_vif.rempty) begin
                rd_txn = new();

                rd_txn.rinc         = rd_vif.rinc;
                rd_txn.rdata        = rd_vif.rdata;
                rd_txn.rempty       = rd_vif.rempty;
                rd_txn.almost_empty = rd_vif.almost_empty;
                rd_txn.timestamp    = $time;

                rd_txn_mail.put(rd_txn);

                case (log_level)
                    1: begin
                        $display(
                            "[RD_MON] transaction @ %0t",
                            rd_txn.timestamp
                        );
                    end

                    2: begin
                        $display(
                            "[RD_MON] time=%0t rdata=%02h rempty=%0b almost_empty=%0b",
                            rd_txn.timestamp,
                            rd_txn.rdata,
                            rd_txn.rempty,
                            rd_txn.almost_empty
                        );
                    end
                endcase
            end
        end
    endtask

endclass
