//============================================================================
// pcie_tlp_engine.v — TLP parser / formatter / router
//
// Parameterized: COMPLETER_ID becomes a parameter so a converted model
// carries the correct Bus/Dev/Fn in completion headers.
// Body unchanged from verified version.
//============================================================================
module pcie_tlp_engine #(
    parameter [15:0] COMPLETER_ID = 16'h0100
)(
    input  wire        clk,
    input  wire        rst_n,

    input  wire [31:0] rx_data,
    input  wire        rx_valid,
    input  wire        rx_start,
    input  wire        rx_end,
    output reg         rx_ready,

    output reg  [31:0] tx_data,
    output reg         tx_valid,
    output reg         tx_start,
    output reg         tx_end,
    input  wire        tx_ready,

    output reg         cfg_wr_en,
    output reg         cfg_rd_en,
    output reg  [7:0]  cfg_addr,
    output reg  [31:0] cfg_wr_data,
    input  wire [31:0] cfg_rd_data,
    input  wire [31:0] bar0_value,
    input  wire [15:0] command_reg,

    output reg         axi_op_valid,
    output reg         axi_op_write,
    output reg  [31:0] axi_op_addr,
    output reg  [31:0] axi_op_wdata,
    input  wire        axi_op_ready,
    input  wire        axi_done,
    input  wire [31:0] axi_rdata
);

    localparam [1:0] FMT_3DW_WD = 2'b10;
    localparam [4:0] T_MEM      = 5'b00000;
    localparam [4:0] T_CFG      = 5'b00100;

    localparam [31:0] H0_CPL  = 32'h0A00_0000;
    localparam [31:0] H0_CPLD = 32'h4A00_0001;

    localparam S_RX_HDR0 = 4'd0;
    localparam S_RX_HDR1 = 4'd1;
    localparam S_RX_HDR2 = 4'd2;
    localparam S_RX_DATA = 4'd3;
    localparam S_RX_LCRC = 4'd4;
    localparam S_PROC    = 4'd5;
    localparam S_AXI_W   = 4'd6;
    localparam S_TX_H0   = 4'd7;
    localparam S_TX_H1   = 4'd8;
    localparam S_TX_H2   = 4'd9;
    localparam S_TX_D    = 4'd10;
    localparam S_TX_L    = 4'd11;

    reg [3:0]  state;

    reg [31:0] hdr0, hdr1, hdr2;
    reg [31:0] rx_dw;
    reg [15:0] req_id;
    reg [7:0]  req_tag;

    reg [31:0] tx_hdr0, tx_hdr1, tx_hdr2;
    reg [31:0] tx_payload;
    reg        tx_has_data;

    reg        lcrc_init, lcrc_valid, lcrc_finalize;
    reg [31:0] lcrc_data_in;
    wire [31:0] lcrc_value;

    pcie_lcrc u_lcrc (
        .clk       (clk),
        .rst_n     (rst_n),
        .init      (lcrc_init),
        .data_valid(lcrc_valid),
        .data_in   (lcrc_data_in),
        .finalize  (lcrc_finalize),
        .lcrc_out  (lcrc_value)
    );

    wire        fmt_has_data = (hdr0[30:29] == FMT_3DW_WD);
    wire [4:0]  tlp_type     = hdr0[28:24];
    wire        is_cfg_tlp   = (tlp_type == T_CFG);

    wire [31:0] mem_addr_word = {hdr2[31:2], 2'b00};
    wire        bar_hit       = (mem_addr_word[31:16] == bar0_value[31:16]);
    wire        mse_en        = command_reg[1];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state         <= S_RX_HDR0;
            rx_ready      <= 1'b1;
            tx_data       <= 32'h0;
            tx_valid      <= 1'b0;
            tx_start      <= 1'b0;
            tx_end        <= 1'b0;
            cfg_wr_en     <= 1'b0;
            cfg_rd_en     <= 1'b0;
            cfg_addr      <= 8'h0;
            cfg_wr_data   <= 32'h0;
            axi_op_valid  <= 1'b0;
            axi_op_write  <= 1'b0;
            axi_op_addr   <= 32'h0;
            axi_op_wdata  <= 32'h0;
            hdr0          <= 32'h0;
            hdr1          <= 32'h0;
            hdr2          <= 32'h0;
            rx_dw         <= 32'h0;
            req_id        <= 16'h0;
            req_tag       <= 8'h0;
            tx_hdr0       <= 32'h0;
            tx_hdr1       <= 32'h0;
            tx_hdr2       <= 32'h0;
            tx_payload    <= 32'h0;
            tx_has_data   <= 1'b0;
            lcrc_init     <= 1'b0;
            lcrc_valid    <= 1'b0;
            lcrc_finalize <= 1'b0;
            lcrc_data_in  <= 32'h0;
        end else begin
            cfg_wr_en     <= 1'b0;
            cfg_rd_en     <= 1'b0;
            lcrc_init     <= 1'b0;
            lcrc_valid    <= 1'b0;
            lcrc_finalize <= 1'b0;
            axi_op_valid  <= 1'b0;
            tx_valid      <= 1'b0;
            tx_start      <= 1'b0;
            tx_end        <= 1'b0;

            case (state)

            S_RX_HDR0: begin
                rx_ready <= 1'b1;
                if (rx_valid && rx_start) begin
                    hdr0     <= rx_data;
                    rx_ready <= 1'b0;
                    state    <= S_RX_HDR1;
                end
            end
            S_RX_HDR1: begin
                if (rx_valid) begin
                    hdr1    <= rx_data;
                    req_id  <= rx_data[31:16];
                    req_tag <= rx_data[15:8];
                    state   <= S_RX_HDR2;
                end
            end
            S_RX_HDR2: begin
                if (rx_valid) begin
                    hdr2 <= rx_data;
                    if (hdr0[30:29] == FMT_3DW_WD) state <= S_RX_DATA;
                    else                           state <= S_RX_LCRC;
                end
            end
            S_RX_DATA: begin
                if (rx_valid) begin
                    rx_dw <= rx_data;
                    state <= S_RX_LCRC;
                end
            end
            S_RX_LCRC: begin
                if (rx_valid) state <= S_PROC;
            end

            S_PROC: begin
                if (is_cfg_tlp) begin
                    cfg_addr <= {hdr2[7:2], 2'b00};
                    if (fmt_has_data) begin
                        cfg_wr_en   <= 1'b1;
                        cfg_wr_data <= rx_dw;
                        tx_hdr0     <= H0_CPL;
                        tx_hdr1     <= {COMPLETER_ID, 3'b000, 1'b0, 12'd0};
                        tx_hdr2     <= {req_id, req_tag, 1'b0, 7'd0};
                        tx_has_data <= 1'b0;
                        state       <= S_TX_H0;
                    end else begin
                        cfg_rd_en <= 1'b1;
                        state     <= S_AXI_W;
                    end
                end else if (tlp_type == T_MEM) begin
                    if (!bar_hit || !mse_en) begin
                        state    <= S_RX_HDR0;
                        rx_ready <= 1'b1;
                    end else if (fmt_has_data) begin
                        axi_op_valid <= 1'b1;
                        axi_op_write <= 1'b1;
                        axi_op_addr  <= mem_addr_word;
                        axi_op_wdata <= rx_dw;
                        state        <= S_AXI_W;
                    end else begin
                        axi_op_valid <= 1'b1;
                        axi_op_write <= 1'b0;
                        axi_op_addr  <= mem_addr_word;
                        state        <= S_AXI_W;
                    end
                end else begin
                    state    <= S_RX_HDR0;
                    rx_ready <= 1'b1;
                end
            end

            S_AXI_W: begin
                if (is_cfg_tlp && !fmt_has_data) begin
                    tx_hdr0     <= H0_CPLD;
                    tx_hdr1     <= {COMPLETER_ID, 3'b000, 1'b0, 12'd4};
                    tx_hdr2     <= {req_id, req_tag, 1'b0, 7'd0};
                    tx_payload  <= cfg_rd_data;
                    tx_has_data <= 1'b1;
                    state       <= S_TX_H0;
                end else if (axi_done) begin
                    if (axi_op_write) begin
                        state    <= S_RX_HDR0;
                        rx_ready <= 1'b1;
                    end else begin
                        tx_hdr0     <= H0_CPLD;
                        tx_hdr1     <= {COMPLETER_ID, 3'b000, 1'b0, 12'd4};
                        tx_hdr2     <= {req_id, req_tag, 1'b0, 7'd0};
                        tx_payload  <= axi_rdata;
                        tx_has_data <= 1'b1;
                        state       <= S_TX_H0;
                    end
                end
            end

            S_TX_H0: begin
                if (tx_ready) begin
                    tx_valid     <= 1'b1;
                    tx_start     <= 1'b1;
                    tx_data      <= tx_hdr0;
                    lcrc_init    <= 1'b1;
                    lcrc_valid   <= 1'b1;
                    lcrc_data_in <= tx_hdr0;
                    state        <= S_TX_H1;
                end
            end
            S_TX_H1: begin
                if (tx_ready) begin
                    tx_valid     <= 1'b1;
                    tx_data      <= tx_hdr1;
                    lcrc_valid   <= 1'b1;
                    lcrc_data_in <= tx_hdr1;
                    state        <= S_TX_H2;
                end
            end
            S_TX_H2: begin
                if (tx_ready) begin
                    tx_valid     <= 1'b1;
                    tx_data      <= tx_hdr2;
                    lcrc_valid   <= 1'b1;
                    lcrc_data_in <= tx_hdr2;
                    if (tx_has_data) state <= S_TX_D;
                    else begin
                        lcrc_finalize <= 1'b1;
                        state         <= S_TX_L;
                    end
                end
            end
            S_TX_D: begin
                if (tx_ready) begin
                    tx_valid      <= 1'b1;
                    tx_data       <= tx_payload;
                    lcrc_valid    <= 1'b1;
                    lcrc_data_in  <= tx_payload;
                    lcrc_finalize <= 1'b1;
                    state         <= S_TX_L;
                end
            end
            S_TX_L: begin
                if (tx_ready) begin
                    tx_valid <= 1'b1;
                    tx_data  <= lcrc_value;
                    tx_end   <= 1'b1;
                    state    <= S_RX_HDR0;
                    rx_ready <= 1'b1;
                end
            end

            default: state <= S_RX_HDR0;
            endcase
        end
    end

endmodule