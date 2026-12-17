module add8_axi_lite #(
    parameter int ADDR_WIDTH = 32,
    parameter int DATA_WIDTH = 32
)(
    input  logic                  aclk,
    input  logic                  aresetn,

    // AXI4-Lite slave
    input  logic [ADDR_WIDTH-1:0] s_axi_awaddr,
    input  logic                  s_axi_awvalid,
    output logic                  s_axi_awready,
    input  logic [DATA_WIDTH-1:0] s_axi_wdata,
    input  logic [DATA_WIDTH/8-1:0] s_axi_wstrb,
    input  logic                  s_axi_wvalid,
    output logic                  s_axi_wready,
    output logic [1:0]            s_axi_bresp,
    output logic                  s_axi_bvalid,
    input  logic                  s_axi_bready,

    input  logic [ADDR_WIDTH-1:0] s_axi_araddr,
    input  logic                  s_axi_arvalid,
    output logic                  s_axi_arready,
    output logic [DATA_WIDTH-1:0] s_axi_rdata,
    output logic [1:0]            s_axi_rresp,
    output logic                  s_axi_rvalid,
    input  logic                  s_axi_rready
);

    
logic [7:0] reg_a, reg_b;
logic [7:0] reg_result;

// Умножение в GF(2^8), неприводимый полином 0x11D
function automatic logic [7:0] gf256_mul(
    input logic [7:0] a,
    input logic [7:0] b
);
    logic [7:0] p;
    logic [7:0] aa;
    logic [7:0] bb;
    integer i;

    begin
        p  = 8'h00;
        aa = a;
        bb = b;

        for (i = 0; i < 8; i = i + 1) begin

            if (bb[0])
                p = p ^ aa;

            if (aa[7])
                aa = (aa << 1) ^ 8'h1D;
            else
                aa = aa << 1;

            bb = bb >> 1;
        end

        gf256_mul = p;
    end
endfunction

always_comb begin
    reg_result = gf256_mul(reg_a, reg_b);
end


    // ---- Запись (AW + W) ----
    assign s_axi_awready = s_axi_wvalid && !s_axi_bvalid;
    assign s_axi_wready  = s_axi_awvalid && !s_axi_bvalid;

    always_ff @(posedge aclk or negedge aresetn) begin
        if (!aresetn) begin
            s_axi_bvalid <= 1'b0;
            reg_a        <= '0;
            reg_b        <= '0;
        end else begin
            if (s_axi_awvalid && s_axi_wvalid && !s_axi_bvalid) begin
                case (s_axi_awaddr[ADDR_WIDTH-1:2])
                    30'h0: reg_a <= s_axi_wdata[7:0]; // смещение 0x0
                    30'h1: reg_b <= s_axi_wdata[7:0]; // смещение 0x4
                    default: ;
                endcase
                s_axi_bvalid <= 1'b1;
                s_axi_bresp  <= 2'b00; // OKAY
            end else if (s_axi_bvalid && s_axi_bready) begin
                s_axi_bvalid <= 1'b0;
            end
        end
    end

    // ---- Чтение (AR + R) ----
    assign s_axi_arready = !s_axi_rvalid;

    always_ff @(posedge aclk or negedge aresetn) begin
        if (!aresetn) begin
            s_axi_rvalid <= 1'b0;
            s_axi_rdata  <= '0;
        end else begin
            if (s_axi_arvalid && s_axi_arready) begin
                case (s_axi_araddr[ADDR_WIDTH-1:2])
                    30'h2: s_axi_rdata <= {24'h0, reg_result};
                    default: s_axi_rdata <= 32'h0;
                endcase
                s_axi_rvalid <= 1'b1;
                s_axi_rresp  <= 2'b00;
            end else if (s_axi_rvalid && s_axi_rready) begin
                s_axi_rvalid <= 1'b0;
            end
        end
    end
/*
always @(posedge aclk) begin
    if (s_axi_awvalid && s_axi_awready)
        $display("[add8] AW addr=%h wdata=%h", s_axi_awaddr, s_axi_wdata);
    if (s_axi_arvalid && s_axi_arready)
        $display("[add8] AR addr=%h", s_axi_araddr);
    if (s_axi_rvalid && s_axi_rready)
        $display("[add8] R data=%h", s_axi_rdata);
end
*/
endmodule