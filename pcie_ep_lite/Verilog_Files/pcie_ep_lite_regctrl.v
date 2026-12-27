//============================================================================
// pcie_ep_lite_regctrl.v — 8-pin register-control wrapper
//
// Register map (address 0..7):
//   0: CTRL   [0] start pulse
//   1: CMD    [1:0] op (0=cfg_rd, 1=cfg_wr, 2=mem_rd, 3=mem_wr)
//             [7:2] cfg offset >> 2
//   2: ADDR   [31:0] memory address (mem ops)
//   3: WDATA  [31:0] write payload
//   4: STATUS [0] busy   [1] done   [2] fail
//   5: RDATA  [31:0] last read result
//   6: VID    [15:0] Vendor ID  [31:16] Device ID
//   7: BAR0   [31:0] BAR0 value
//
// FIXES vs previous version:
//   A. OP_SEND2: use op_type[0] to select data word (was op_type[1])
//   B. OP_RECV: latch Fmt from first word; CplD (5 words) captures payload
//      on word 4 and declares done on word 5; Cpl (4 words) declares done
//      on word 4 with no payload
//============================================================================
module pcie_ep_lite_regctrl (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        cs,
    input  wire        we,
    input  wire        re,
    input  wire [2:0]  addr,
    input  wire [31:0] wdata,
    output reg  [31:0] rdata
);

    // ---- register file ----
    reg [31:0] ctrl_reg;
    reg [31:0] cmd_reg;
    reg [31:0] addr_reg;
    reg [31:0] wdata_reg;
    reg [31:0] status_reg;
    reg [31:0] rdata_reg;
    reg [31:0] vid_reg;
    reg [31:0] bar0_reg;

    // ---- DUT connections ----
    reg  [31:0] rx_data;
    reg         rx_valid;
    reg         rx_start;
    reg         rx_end;
    wire        rx_ready;
    wire [31:0] tx_data;
    wire        tx_valid;
    wire        tx_start;
    wire        tx_end;

    wire [31:0] m_awaddr, m_wdata, m_araddr, m_rdata;
    wire        m_awvalid, m_awready, m_wvalid, m_wready;
    wire        m_bvalid, m_bready, m_arvalid, m_arready, m_rvalid, m_rready;
    wire [3:0]  m_wstrb;
    wire [1:0]  m_bresp, m_rresp;

    pcie_ep_lite_top u_dut (
        .clk(clk), .rst_n(rst_n),
        .rx_data(rx_data), .rx_valid(rx_valid), .rx_start(rx_start),
        .rx_end(rx_end), .rx_ready(rx_ready),
        .tx_data(tx_data), .tx_valid(tx_valid), .tx_start(tx_start),
        .tx_end(tx_end), .tx_ready(1'b1),
        .m_awaddr(m_awaddr), .m_awvalid(m_awvalid), .m_awready(m_awready),
        .m_wdata(m_wdata), .m_wstrb(m_wstrb),
        .m_wvalid(m_wvalid), .m_wready(m_wready),
        .m_bresp(m_bresp), .m_bvalid(m_bvalid), .m_bready(m_bready),
        .m_araddr(m_araddr), .m_arvalid(m_arvalid), .m_arready(m_arready),
        .m_rdata(m_rdata), .m_rresp(m_rresp),
        .m_rvalid(m_rvalid), .m_rready(m_rready)
    );

    axi_sram_model_synth u_sram (
        .clk(clk), .rst_n(rst_n),
        .m_awaddr(m_awaddr), .m_awvalid(m_awvalid), .m_awready(m_awready),
        .m_wdata(m_wdata), .m_wstrb(m_wstrb),
        .m_wvalid(m_wvalid), .m_wready(m_wready),
        .m_bresp(m_bresp), .m_bvalid(m_bvalid), .m_bready(m_bready),
        .m_araddr(m_araddr), .m_arvalid(m_arvalid), .m_arready(m_arready),
        .m_rdata(m_rdata), .m_rresp(m_rresp),
        .m_rvalid(m_rvalid), .m_rready(m_rready)
    );

    // ---- FSM ----
    localparam OP_IDLE  = 3'd0;
    localparam OP_SEND0 = 3'd1;
    localparam OP_SEND1 = 3'd2;
    localparam OP_SEND2 = 3'd3;
    localparam OP_SENDD = 3'd4;
    localparam OP_SENDL = 3'd5;
    localparam OP_RECV  = 3'd6;
    localparam OP_DRAIN = 3'd7;

    reg [2:0]  op_state;
    reg [31:0] tlp_hdr0, tlp_hdr1, tlp_hdr2, tlp_data;
    reg        expect_cpl;

    reg [3:0]  drain_cnt;
    reg [3:0]  recv_cnt;
    reg [1:0]  recv_fmt;   // FIX B: latched from first received word

    wire       launch   = ctrl_reg[0] && (op_state == OP_IDLE);
    wire [1:0] op_type  = cmd_reg[1:0];

    // ---- header construction ----
    always @(*) begin
        tlp_hdr0   = 32'h0;
        tlp_hdr1   = 32'h0;
        tlp_hdr2   = 32'h0;
        tlp_data   = 32'h0;
        expect_cpl = 1'b1;
        case (op_type)
            2'd0: begin
                tlp_hdr0   = 32'h0400_0000;
                tlp_hdr1   = {16'hABCD, 8'h01, 4'hF, 4'hF};
                tlp_hdr2   = {24'h0, cmd_reg[7:2], 2'b00};
                expect_cpl = 1'b1;
            end
            2'd1: begin
                tlp_hdr0   = 32'h4400_0001;
                tlp_hdr1   = {16'hABCD, 8'h02, 4'hF, 4'hF};
                tlp_hdr2   = {24'h0, cmd_reg[7:2], 2'b00};
                tlp_data   = wdata_reg;
                expect_cpl = 1'b1;
            end
            2'd2: begin
                tlp_hdr0   = 32'h0000_0000;
                tlp_hdr1   = {16'hABCD, 8'h03, 4'hF, 4'hF};
                tlp_hdr2   = {addr_reg[31:2], 2'b00};
                expect_cpl = 1'b1;
            end
            2'd3: begin
                tlp_hdr0   = 32'h4000_0001;
                tlp_hdr1   = {16'hABCD, 8'h04, 4'hF, 4'hF};
                tlp_hdr2   = {addr_reg[31:2], 2'b00};
                tlp_data   = wdata_reg;
                expect_cpl = 1'b0;
            end
        endcase
    end

    // ---- op FSM ----
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            op_state   <= OP_IDLE;
            rx_data    <= 32'h0;
            rx_valid   <= 1'b0;
            rx_start   <= 1'b0;
            rx_end     <= 1'b0;
            status_reg <= 32'h0;
            rdata_reg  <= 32'h0;
            recv_cnt   <= 4'h0;
            recv_fmt   <= 2'b00;
            drain_cnt  <= 4'h0;
            ctrl_reg   <= 32'h0;
        end else begin
            rx_valid <= 1'b0;
            rx_start <= 1'b0;
            rx_end   <= 1'b0;

            if (launch) begin
                ctrl_reg[0]   <= 1'b0;
                status_reg[0] <= 1'b1;
                status_reg[1] <= 1'b0;
                status_reg[2] <= 1'b0;
                recv_cnt      <= 4'h0;
                recv_fmt      <= 2'b00;
                drain_cnt     <= 4'h0;
                op_state      <= OP_SEND0;
            end

            case (op_state)
            OP_IDLE: ;
            OP_SEND0: begin
                rx_data  <= tlp_hdr0;
                rx_valid <= 1'b1;
                rx_start <= 1'b1;
                op_state <= OP_SEND1;
            end
            OP_SEND1: begin
                rx_data  <= tlp_hdr1;
                rx_valid <= 1'b1;
                op_state <= OP_SEND2;
            end
            OP_SEND2: begin
                rx_data  <= tlp_hdr2;
                rx_valid <= 1'b1;
                // FIX A: write ops are 2'd1 and 2'd3; use low bit
                op_state <= op_type[0] ? OP_SENDD : OP_SENDL;
            end
            OP_SENDD: begin
                rx_data  <= tlp_data;
                rx_valid <= 1'b1;
                op_state <= OP_SENDL;
            end
            OP_SENDL: begin
                rx_data  <= 32'hDEAD_BEEF;
                rx_valid <= 1'b1;
                rx_end   <= 1'b1;
                op_state <= expect_cpl ? OP_RECV : OP_DRAIN;
            end

            // FIX B: distinguish Cpl vs CplD by first received word
            OP_RECV: begin
                if (tx_valid) begin
                    if (recv_cnt == 4'd0)
                        recv_fmt <= tx_data[30:29];

                    if (recv_fmt == 2'b10) begin
                        // CplD: 5 words total
                        if (recv_cnt == 4'd3)
                            rdata_reg <= tx_data;
                        if (recv_cnt == 4'd4) begin
                            status_reg[0] <= 1'b0;
                            status_reg[1] <= 1'b1;
                            op_state      <= OP_IDLE;
                        end
                    end else begin
                        // Cpl: 4 words total
                        if (recv_cnt == 4'd3) begin
                            status_reg[0] <= 1'b0;
                            status_reg[1] <= 1'b1;
                            op_state      <= OP_IDLE;
                        end
                    end

                    recv_cnt <= recv_cnt + 4'h1;
                end
            end

            OP_DRAIN: begin
                if (drain_cnt >= 4'd12) begin
                    drain_cnt     <= 4'h0;
                    status_reg[0] <= 1'b0;
                    status_reg[1] <= 1'b1;
                    op_state      <= OP_IDLE;
                end else begin
                    drain_cnt <= drain_cnt + 4'h1;
                end
            end

            default: op_state <= OP_IDLE;
            endcase
        end
    end

    // ---- cache VID/BAR0 after config reads (informational, optional) ----
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            vid_reg  <= 32'h0;
            bar0_reg <= 32'h0;
        end else if (status_reg[1] && op_type == 2'd0) begin
            case (cmd_reg[7:2])
                6'h00: vid_reg  <= rdata_reg;
                6'h04: bar0_reg <= rdata_reg;
                default: ;
            endcase
        end
    end

    // ---- register write ----
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cmd_reg   <= 32'h0;
            addr_reg  <= 32'h0;
            wdata_reg <= 32'h0;
        end else if (cs && we) begin
            case (addr)
                3'd0: ctrl_reg  <= wdata;
                3'd1: cmd_reg   <= wdata;
                3'd2: addr_reg  <= wdata;
                3'd3: wdata_reg <= wdata;
                default: ;
            endcase
        end
    end

    // ---- register read ----
    always @(*) begin
        if (!cs || !re) begin
            rdata = 32'h0;
        end else begin
            case (addr)
                3'd0: rdata = ctrl_reg;
                3'd1: rdata = cmd_reg;
                3'd2: rdata = addr_reg;
                3'd3: rdata = wdata_reg;
                3'd4: rdata = status_reg;
                3'd5: rdata = rdata_reg;
                3'd6: rdata = vid_reg;
                3'd7: rdata = bar0_reg;
                default: rdata = 32'h0;
            endcase
        end
    end

endmodule