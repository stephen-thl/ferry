`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// axis_async_fifo: async FIFO with AXI4-Stream slave / master ports
// -----------------------------------------------------------------------------
// Wraps the Cummings async FIFO with an AXI4-Stream slave port (write side,
// s_aclk) and an AXI4-Stream master port (read side, m_aclk).
//
//   s_axis_tready = s_aresetn && !wfull     (low while the write side is in reset)
//   write         = s_axis_tvalid && s_axis_tready
//   m_axis_tvalid = !rempty
//   read          = m_axis_tvalid && m_axis_tready
//
// The fifo reads memory asynchronously (rdata = mem[raddr]), so the head word
// is already on m_axis_t* while m_axis_tvalid is high: first-word fall-through.
// The payload stays stable while the sink stalls because raddr only moves on a
// read and the writer never overwrites an unread slot.
//
// Sideband signals are stored next to tdata in one fifo word:
//
//   word = { tdest, tid, tuser, tstrb, tkeep, tlast, tdata }
//
// A sideband whose *_EN parameter is 0 is not stored. Its s_axis_* input is
// ignored and its m_axis_* output is driven with the AXI4-Stream default:
// tkeep all ones, tstrb = tkeep, tuser/tid/tdest all zeros. The ports always
// exist (width at least 1) so the port list does not change with parameters.
//
// Assumptions:
//   - s_aresetn and m_aresetn are asserted together and released
//     synchronously to their own clock (reset synchronizers live outside).
// -----------------------------------------------------------------------------

module axis_async_fifo #(
    parameter int unsigned DATA_W  = 8,
    parameter int unsigned ADDR_W  = 4,
    parameter int unsigned DEPTH   = 1 << ADDR_W,

    // sideband enables and widths
    parameter bit          KEEP_EN = 1'b0,
    parameter bit          STRB_EN = 1'b0,
    parameter bit          USER_EN = 1'b0,
    parameter bit          ID_EN   = 1'b0,
    parameter bit          DEST_EN = 1'b0,

    parameter int unsigned USER_W  = 1,
    parameter int unsigned ID_W    = 1,
    parameter int unsigned DEST_W  = 1,

    // derived, do not override
    parameter int unsigned KEEP_W  = (DATA_W + 7) / 8
) (
    // slave port (write side)
    input  logic              s_aclk,
    input  logic              s_aresetn,
    input  logic              s_axis_tvalid,
    output logic              s_axis_tready,
    input  logic [DATA_W-1:0] s_axis_tdata,
    input  logic              s_axis_tlast,
    input  logic [KEEP_W-1:0] s_axis_tkeep,
    input  logic [KEEP_W-1:0] s_axis_tstrb,
    input  logic [USER_W-1:0] s_axis_tuser,
    input  logic [ID_W-1:0]   s_axis_tid,
    input  logic [DEST_W-1:0] s_axis_tdest,
    output logic              s_almost_full,

    // master port (read side)
    input  logic              m_aclk,
    input  logic              m_aresetn,
    output logic              m_axis_tvalid,
    input  logic              m_axis_tready,
    output logic [DATA_W-1:0] m_axis_tdata,
    output logic              m_axis_tlast,
    output logic [KEEP_W-1:0] m_axis_tkeep,
    output logic [KEEP_W-1:0] m_axis_tstrb,
    output logic [USER_W-1:0] m_axis_tuser,
    output logic [ID_W-1:0]   m_axis_tid,
    output logic [DEST_W-1:0] m_axis_tdest,
    output logic              m_almost_empty
);

    // -------------------------------------------------------------------------
    // Fifo word layout
    // -------------------------------------------------------------------------
    localparam int unsigned KEEP_S = KEEP_EN ? KEEP_W : 0;   // stored widths
    localparam int unsigned STRB_S = STRB_EN ? KEEP_W : 0;
    localparam int unsigned USER_S = USER_EN ? USER_W : 0;
    localparam int unsigned ID_S   = ID_EN   ? ID_W   : 0;
    localparam int unsigned DEST_S = DEST_EN ? DEST_W : 0;

    localparam int unsigned LAST_O = DATA_W;                 // bit offsets
    localparam int unsigned KEEP_O = LAST_O + 1;
    localparam int unsigned STRB_O = KEEP_O + KEEP_S;
    localparam int unsigned USER_O = STRB_O + STRB_S;
    localparam int unsigned ID_O   = USER_O + USER_S;
    localparam int unsigned DEST_O = ID_O   + ID_S;
    localparam int unsigned WORD_W = DEST_O + DEST_S;

    // -------------------------------------------------------------------------
    // Parameter checks
    // -------------------------------------------------------------------------
    if ((KEEP_EN || STRB_EN) && (DATA_W % 8 != 0)) begin : g_chk_keep_w
        $error("axis_async_fifo: tkeep/tstrb need DATA_W to be a multiple of 8 (DATA_W=%0d)", DATA_W);
    end
    if (DEPTH != (1 << ADDR_W)) begin : g_chk_depth
        $error("axis_async_fifo: DEPTH must be 2**ADDR_W (DEPTH=%0d, ADDR_W=%0d)", DEPTH, ADDR_W);
    end
    if (ADDR_W < 2) begin : g_chk_addr_w
        $error("axis_async_fifo: ADDR_W must be at least 2 (ADDR_W=%0d)", ADDR_W);
    end

    // -------------------------------------------------------------------------
    // Internal signals
    // -------------------------------------------------------------------------
    logic              wfull;
    logic              rempty;
    logic              winc;
    logic              rinc;
    logic [WORD_W-1:0] wword;
    logic [WORD_W-1:0] rword;

    // -------------------------------------------------------------------------
    // Bug injection, simulation only
    // -------------------------------------------------------------------------
    // Compile with +define+BUG_INJECT and run with +bug_ready: s_axis_tready
    // ignores full, so the source sees a handshake even when the fifo is full
    // and the fifo silently drops that beat. Without the define the logic is
    // not there at all, so synthesis never sees it.
`ifdef BUG_INJECT
    bit bug_ready;

    initial begin
        bug_ready = $test$plusargs("bug_ready");
        if (bug_ready) $display("[BUG] s_axis_tready ignores full, beats will be lost");
    end
`else
    localparam bit bug_ready = 1'b0;
`endif

    // -------------------------------------------------------------------------
    // AXI4-Stream handshake mapping
    // -------------------------------------------------------------------------
    // tready is held low during reset, so no beat is accepted (and nothing is
    // written to memory) while the write side is in reset.
    assign s_axis_tready = s_aresetn && (!wfull || bug_ready);
    assign winc          = s_axis_tvalid && s_aresetn;   // fifo gates it with !wfull

    assign m_axis_tvalid = !rempty;
    assign rinc          = m_axis_tvalid && m_axis_tready;

    // -------------------------------------------------------------------------
    // Pack / unpack: tdata and tlast
    // -------------------------------------------------------------------------
    assign wword[DATA_W-1:0] = s_axis_tdata;
    assign wword[LAST_O]     = s_axis_tlast;

    assign m_axis_tdata      = rword[DATA_W-1:0];
    assign m_axis_tlast      = rword[LAST_O];

    // -------------------------------------------------------------------------
    // Pack / unpack: optional sideband
    // -------------------------------------------------------------------------
    if (KEEP_EN) begin : g_keep
        assign wword[KEEP_O +: KEEP_W] = s_axis_tkeep;
        assign m_axis_tkeep            = rword[KEEP_O +: KEEP_W];
    end
    else begin : g_no_keep
        assign m_axis_tkeep = '1;
    end

    if (STRB_EN) begin : g_strb
        assign wword[STRB_O +: KEEP_W] = s_axis_tstrb;
        assign m_axis_tstrb            = rword[STRB_O +: KEEP_W];
    end
    else begin : g_no_strb
        assign m_axis_tstrb = m_axis_tkeep;   // spec default: tstrb = tkeep
    end

    if (USER_EN) begin : g_user
        assign wword[USER_O +: USER_W] = s_axis_tuser;
        assign m_axis_tuser            = rword[USER_O +: USER_W];
    end
    else begin : g_no_user
        assign m_axis_tuser = '0;
    end

    if (ID_EN) begin : g_id
        assign wword[ID_O +: ID_W] = s_axis_tid;
        assign m_axis_tid          = rword[ID_O +: ID_W];
    end
    else begin : g_no_id
        assign m_axis_tid = '0;
    end

    if (DEST_EN) begin : g_dest
        assign wword[DEST_O +: DEST_W] = s_axis_tdest;
        assign m_axis_tdest            = rword[DEST_O +: DEST_W];
    end
    else begin : g_no_dest
        assign m_axis_tdest = '0;
    end

    // -------------------------------------------------------------------------
    // FIFO
    // -------------------------------------------------------------------------
    fifo #(
        .DATA_W (WORD_W),
        .ADDR_W (ADDR_W),
        .DEPTH  (DEPTH)
    ) u_fifo (
        .wclk         (s_aclk),
        .wrst_n       (s_aresetn),
        .winc         (winc),
        .wdata        (wword),
        .wfull        (wfull),
        .almost_full  (s_almost_full),

        .rclk         (m_aclk),
        .rrst_n       (m_aresetn),
        .rinc         (rinc),
        .rdata        (rword),
        .rempty       (rempty),
        .almost_empty (m_almost_empty)
    );

endmodule
