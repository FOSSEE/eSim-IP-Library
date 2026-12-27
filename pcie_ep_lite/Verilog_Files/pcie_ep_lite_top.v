//============================================================================
// pcie_ep_lite_top.v — top-level integration (parameterized)
//============================================================================
module pcie_ep_lite_top #(
    parameter [15:0] VENDOR_ID        = 16'h1234,
    parameter [15:0] DEVICE_ID        = 16'h5678,
    parameter [7:0]  REV_ID           = 8'h01,
    parameter [23:0] CLASS_CODE       = 24'h00_0000,
    parameter [15:0] SUBSYS_VENDOR_ID = 16'h0000,
    parameter [15:0] SUBSYS_ID        = 16'h0000,
    parameter [15:0] COMPLETER_ID     = 16'h0100
)(
    input  wire        clk,
    input  wire        rst_n,

    input  wire [31:0] rx_data,
    input  wire        rx_valid,
    input  wire        rx_start,
    input  wire        rx_end,
    output wire        rx_ready,

    output wire [31:0] tx_data,
    output wire        tx_valid,
    output wire        tx_start,
    output wire        tx_end,
    input  wire        tx_ready,

    output wire [31:0] m_awaddr,
    output wire        m_awvalid,
    input  wire        m_awready,
    output wire [31:0] m_wdata,
    output wire [3:0]  m_wstrb,
    output wire        m_wvalid,
    input  wire        m_wready,
    input  wire [1:0]  m_bresp,
    input  wire        m_bvalid,
    output wire        m_bready,
    output wire [31:0] m_araddr,
    output wire        m_arvalid,
    input  wire        m_arready,
    input  wire [31:0] m_rdata,
    input  wire [1:0]  m_rresp,
    input  wire        m_rvalid,
    output wire        m_rready
);

    wire        cfg_wr_en;
    wire        cfg_rd_en;
    wire [7:0]  cfg_addr;
    wire [31:0] cfg_wr_data;
    wire [31:0] cfg_rd_data;
    wire [31:0] bar0_value;
    wire [15:0] command_reg;

    wire        axi_op_valid;
    wire        axi_op_write;
    wire [31:0] axi_op_addr;
    wire [31:0] axi_op_wdata;
    wire        axi_op_ready;
    wire        axi_done;
    wire [31:0] axi_rdata;

    pcie_cfg_space #(
        .VENDOR_ID       (VENDOR_ID),
        .DEVICE_ID       (DEVICE_ID),
        .REV_ID          (REV_ID),
        .CLASS_CODE      (CLASS_CODE),
        .SUBSYS_VENDOR_ID(SUBSYS_VENDOR_ID),
        .SUBSYS_ID       (SUBSYS_ID)
    ) u_cfg (
        .clk        (clk),
        .rst_n      (rst_n),
        .cfg_wr_en  (cfg_wr_en),
        .cfg_rd_en  (cfg_rd_en),
        .cfg_addr   (cfg_addr),
        .cfg_be     (4'b1111),
        .cfg_wr_data(cfg_wr_data),
        .cfg_rd_data(cfg_rd_data),
        .bar0_value (bar0_value),
        .command_reg(command_reg)
    );

    pcie_tlp_engine #(
        .COMPLETER_ID(COMPLETER_ID)
    ) u_tlp (
        .clk         (clk),
        .rst_n       (rst_n),
        .rx_data     (rx_data),
        .rx_valid    (rx_valid),
        .rx_start    (rx_start),
        .rx_end      (rx_end),
        .rx_ready    (rx_ready),
        .tx_data     (tx_data),
        .tx_valid    (tx_valid),
        .tx_start    (tx_start),
        .tx_end      (tx_end),
        .tx_ready    (tx_ready),
        .cfg_wr_en   (cfg_wr_en),
        .cfg_rd_en   (cfg_rd_en),
        .cfg_addr    (cfg_addr),
        .cfg_wr_data (cfg_wr_data),
        .cfg_rd_data (cfg_rd_data),
        .bar0_value  (bar0_value),
        .command_reg (command_reg),
        .axi_op_valid(axi_op_valid),
        .axi_op_write(axi_op_write),
        .axi_op_addr (axi_op_addr),
        .axi_op_wdata(axi_op_wdata),
        .axi_op_ready(axi_op_ready),
        .axi_done    (axi_done),
        .axi_rdata   (axi_rdata)
    );

    pcie_axi_bridge u_axi (
        .clk         (clk),
        .rst_n       (rst_n),
        .axi_op_valid(axi_op_valid),
        .axi_op_write(axi_op_write),
        .axi_op_addr (axi_op_addr),
        .axi_op_wdata(axi_op_wdata),
        .axi_op_ready(axi_op_ready),
        .axi_done    (axi_done),
        .axi_rdata   (axi_rdata),
        .m_awaddr    (m_awaddr),
        .m_awvalid   (m_awvalid),
        .m_awready   (m_awready),
        .m_wdata     (m_wdata),
        .m_wstrb     (m_wstrb),
        .m_wvalid    (m_wvalid),
        .m_wready    (m_wready),
        .m_bresp     (m_bresp),
        .m_bvalid    (m_bvalid),
        .m_bready    (m_bready),
        .m_araddr    (m_araddr),
        .m_arvalid   (m_arvalid),
        .m_arready   (m_arready),
        .m_rdata     (m_rdata),
        .m_rresp     (m_rresp),
        .m_rvalid    (m_rvalid),
        .m_rready    (m_rready)
    );

endmodule