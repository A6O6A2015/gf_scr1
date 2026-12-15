module scr1_dmem_demux #(
    parameter logic [31:0] PERIPH_BASE = 32'h4000_0000,
    parameter logic [31:0] PERIPH_MASK = 32'hFFFF_0000   // 64 KiB
)(
    input  logic        clk,
    input  logic        rst_n,

    // Slave (от SCR1 dmem)
    input  logic [3:0]  s_awid,
    input  logic [31:0] s_awaddr,
    input  logic [7:0]  s_awlen,
    input  logic [2:0]  s_awsize,
    input  logic        s_awvalid,
    output logic        s_awready,
    input  logic [31:0] s_wdata,
    input  logic [3:0]  s_wstrb,
    input  logic        s_wlast,
    input  logic        s_wvalid,
    output logic        s_wready,
    output logic [3:0]  s_bid,
    output logic [1:0]  s_bresp,
    output logic        s_bvalid,
    input  logic        s_bready,
    input  logic [3:0]  s_arid,
    input  logic [31:0] s_araddr,
    input  logic [7:0]  s_arlen,
    input  logic [2:0]  s_arsize,
    input  logic [1:0]  s_arburst,
    input  logic        s_arvalid,
    output logic        s_arready,
    output logic [3:0]  s_rid,
    output logic [31:0] s_rdata,
    output logic [1:0]  s_rresp,
    output logic        s_rlast,
    output logic        s_rvalid,
    input  logic        s_rready,

    // Master 0 (к памяти)
    output logic [3:0]  m0_awid,
    output logic [31:0] m0_awaddr,
    output logic [7:0]  m0_awlen,
    output logic [2:0]  m0_awsize,
    output logic        m0_awvalid,
    input  logic        m0_awready,
    output logic [31:0] m0_wdata,
    output logic [3:0]  m0_wstrb,
    output logic        m0_wlast,
    output logic        m0_wvalid,
    input  logic        m0_wready,
    input  logic [3:0]  m0_bid,
    input  logic [1:0]  m0_bresp,
    input  logic        m0_bvalid,
    output logic        m0_bready,
    output logic [3:0]  m0_arid,
    output logic [31:0] m0_araddr,
    output logic [7:0]  m0_arlen,
    output logic [2:0]  m0_arsize,
    output logic [1:0]  m0_arburst,
    output logic        m0_arvalid,
    input  logic        m0_arready,
    input  logic [3:0]  m0_rid,
    input  logic [31:0] m0_rdata,
    input  logic [1:0]  m0_rresp,
    input  logic        m0_rlast,
    input  logic        m0_rvalid,
    output logic        m0_rready,

    // Master 1 (к периферии, AXI4-Lite)
    output logic [31:0] m1_awaddr,
    output logic        m1_awvalid,
    input  logic        m1_awready,
    output logic [31:0] m1_wdata,
    output logic [3:0]  m1_wstrb,
    output logic        m1_wvalid,
    input  logic        m1_wready,
    input  logic [1:0]  m1_bresp,
    input  logic        m1_bvalid,
    output logic        m1_bready,
    output logic [31:0] m1_araddr,
    output logic        m1_arvalid,
    input  logic        m1_arready,
    input  logic [31:0] m1_rdata,
    input  logic [1:0]  m1_rresp,
    input  logic        m1_rvalid,
    output logic        m1_rready
);

    function logic is_periph(input logic [31:0] addr);
        return ((addr & PERIPH_MASK) == PERIPH_BASE);
    endfunction

    logic       wr_to_periph, rd_to_periph;
    logic [3:0] awid_latched, arid_latched;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_to_periph <= 1'b0;
            rd_to_periph <= 1'b0;
            awid_latched <= '0;
            arid_latched <= '0;
        end else begin
            if (s_awvalid && s_awready) begin
                wr_to_periph <= is_periph(s_awaddr);
                awid_latched <= s_awid;
            end
            if (s_bvalid && s_bready)
                wr_to_periph <= 1'b0;

            if (s_arvalid && s_arready) begin
                rd_to_periph <= is_periph(s_araddr);
                arid_latched <= s_arid;
            end
            if (s_rvalid && s_rready && s_rlast)
                rd_to_periph <= 1'b0;
        end
    end

    // ---- WRITE channel ----
    logic sel_wr_periph;
    assign sel_wr_periph = (s_awvalid && is_periph(s_awaddr)) || wr_to_periph;

    assign m0_awvalid = s_awvalid && !sel_wr_periph;
    assign m0_awid    = s_awid;
    assign m0_awaddr  = s_awaddr;
    assign m0_awlen   = s_awlen;
    assign m0_awsize  = s_awsize;
    assign m0_wvalid  = s_wvalid && !sel_wr_periph;
    assign m0_wdata   = s_wdata;
    assign m0_wstrb   = s_wstrb;
    assign m0_wlast   = s_wlast;
    assign m0_bready  = s_bready && !wr_to_periph;

    assign m1_awvalid = s_awvalid && sel_wr_periph;
    assign m1_awaddr  = s_awaddr - PERIPH_BASE;
    assign m1_wvalid  = s_wvalid && sel_wr_periph;
    assign m1_wdata   = s_wdata;
    assign m1_wstrb   = s_wstrb;
    assign m1_bready  = s_bready && wr_to_periph;

    assign s_awready  = sel_wr_periph ? m1_awready : m0_awready;
    assign s_wready   = sel_wr_periph ? m1_wready  : m0_wready;
    assign s_bvalid   = wr_to_periph ? m1_bvalid : m0_bvalid;
    assign s_bresp    = wr_to_periph ? m1_bresp  : m0_bresp;
    assign s_bid      = wr_to_periph ? awid_latched : m0_bid;

    // ---- READ channel ----
    logic sel_rd_periph;
    assign sel_rd_periph = (s_arvalid && is_periph(s_araddr)) || rd_to_periph;

    assign m0_arvalid = s_arvalid && !sel_rd_periph;
    assign m0_arid    = s_arid;
    assign m0_araddr  = s_araddr;
    assign m0_arlen   = s_arlen;
    assign m0_arsize  = s_arsize;
    assign m0_arburst = s_arburst;
    assign m0_rready  = s_rready && !rd_to_periph;

    assign m1_arvalid = s_arvalid && sel_rd_periph;
    assign m1_araddr  = s_araddr - PERIPH_BASE;
    assign m1_rready  = s_rready && rd_to_periph;

    assign s_arready  = sel_rd_periph ? m1_arready : m0_arready;
    assign s_rvalid   = rd_to_periph ? m1_rvalid : m0_rvalid;
    assign s_rdata    = rd_to_periph ? m1_rdata  : m0_rdata;
    assign s_rresp    = rd_to_periph ? m1_rresp  : m0_rresp;
    assign s_rlast    = rd_to_periph ? 1'b1      : m0_rlast;
    assign s_rid      = rd_to_periph ? arid_latched : m0_rid;

endmodule