//============================================================================
// axi_sram_model.v — minimal AXI4-Lite slave with 1 KB of memory
// TB-only. Never goes through NgVeri, so 'initial' is allowed.
//============================================================================
module axi_sram_model (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [31:0] m_awaddr,
    input  wire        m_awvalid,
    output reg         m_awready,
    input  wire [31:0] m_wdata,
    input  wire [3:0]  m_wstrb,
    input  wire        m_wvalid,
    output reg         m_wready,
    output reg  [1:0]  m_bresp,
    output reg         m_bvalid,
    input  wire        m_bready,
    input  wire [31:0] m_araddr,
    input  wire        m_arvalid,
    output reg         m_arready,
    output reg  [31:0] m_rdata,
    output reg  [1:0]  m_rresp,
    output reg         m_rvalid,
    input  wire        m_rready
);

    reg [31:0] mem [0:255];
    reg [31:0] awaddr_latch;
    reg [31:0] wdata_latch;

    integer i;
    initial begin
        for (i = 0; i < 256; i = i + 1) mem[i] = 32'h0;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            m_awready    <= 1'b1;
            m_wready     <= 1'b1;
            m_bvalid     <= 1'b0;
            m_bresp      <= 2'b00;
            awaddr_latch <= 32'h0;
            wdata_latch  <= 32'h0;
        end else begin
            if (m_awvalid && m_awready) begin
                awaddr_latch <= m_awaddr;
                m_awready    <= 1'b0;
            end
            if (m_wvalid && m_wready) begin
                wdata_latch <= m_wdata;
                m_wready    <= 1'b0;
            end
            if (!m_awready && !m_wready && !m_bvalid) begin
                mem[awaddr_latch[9:2]] <= wdata_latch;
                m_bvalid <= 1'b1;
                m_bresp  <= 2'b00;
            end
            if (m_bvalid && m_bready) begin
                m_bvalid  <= 1'b0;
                m_awready <= 1'b1;
                m_wready  <= 1'b1;
            end
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            m_arready <= 1'b1;
            m_rvalid  <= 1'b0;
            m_rdata   <= 32'h0;
            m_rresp   <= 2'b00;
        end else begin
            if (m_arvalid && m_arready) begin
                m_arready <= 1'b0;
                m_rdata   <= mem[m_araddr[9:2]];
                m_rvalid  <= 1'b1;
                m_rresp   <= 2'b00;
            end
            if (m_rvalid && m_rready) begin
                m_rvalid  <= 1'b0;
                m_arready <= 1'b1;
            end
        end
    end

endmodule