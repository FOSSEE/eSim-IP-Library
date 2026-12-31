//============================================================================
// pcie_axi_bridge.v — AXI4-Lite master, one outstanding transaction
//
// Request pulse (axi_op_valid) accepted only while axi_op_ready is high.
// axi_done pulses for exactly one cycle when the transaction completes.
// For reads, axi_rdata is valid on the same cycle as axi_done.
//============================================================================
module pcie_axi_bridge (
    input  wire        clk,
    input  wire        rst_n,

    // Request interface (from TLP engine)
    input  wire        axi_op_valid,
    input  wire        axi_op_write,
    input  wire [31:0] axi_op_addr,
    input  wire [31:0] axi_op_wdata,
    output wire        axi_op_ready,
    output reg         axi_done,
    output reg  [31:0] axi_rdata,

    // AXI4-Lite Master
    output reg  [31:0] m_awaddr,
    output reg         m_awvalid,
    input  wire        m_awready,
    output reg  [31:0] m_wdata,
    output reg  [3:0]  m_wstrb,
    output reg         m_wvalid,
    input  wire        m_wready,
    input  wire [1:0]  m_bresp,
    input  wire        m_bvalid,
    output reg         m_bready,
    output reg  [31:0] m_araddr,
    output reg         m_arvalid,
    input  wire        m_arready,
    input  wire [31:0] m_rdata,
    input  wire [1:0]  m_rresp,
    input  wire        m_rvalid,
    output reg         m_rready
);

    localparam S_IDLE  = 3'd0;
    localparam S_RD_AR = 3'd1;
    localparam S_RD_R  = 3'd2;
    localparam S_WR_AW = 3'd3;
    localparam S_WR_B  = 3'd4;

    reg [2:0] state;

    // Combinational ready — high only when FSM is in IDLE and out of reset
    assign axi_op_ready = (state == S_IDLE) && rst_n;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= S_IDLE;
            axi_done  <= 1'b0;
            axi_rdata <= 32'h0;
            m_awaddr  <= 32'h0;
            m_awvalid <= 1'b0;
            m_wdata   <= 32'h0;
            m_wstrb   <= 4'h0;
            m_wvalid  <= 1'b0;
            m_bready  <= 1'b0;
            m_araddr  <= 32'h0;
            m_arvalid <= 1'b0;
            m_rready  <= 1'b0;
        end else begin
            axi_done <= 1'b0;   // default: pulse for one cycle only

            case (state)

            //------------------------------------------------------------
            S_IDLE: begin
                if (axi_op_valid) begin
                    if (axi_op_write) begin
                        m_awaddr  <= axi_op_addr;
                        m_awvalid <= 1'b1;
                        m_wdata   <= axi_op_wdata;
                        m_wstrb   <= 4'b1111;
                        m_wvalid  <= 1'b1;
                        state     <= S_WR_AW;
                    end else begin
                        m_araddr  <= axi_op_addr;
                        m_arvalid <= 1'b1;
                        state     <= S_RD_AR;
                    end
                end
            end

            //------------------------------------------------------------
            // Read: AR handshake
            S_RD_AR: begin
                if (m_arready) begin
                    m_arvalid <= 1'b0;
                    m_rready  <= 1'b1;
                    state     <= S_RD_R;
                end
            end

            // Read: R handshake
            S_RD_R: begin
                if (m_rvalid) begin
                    axi_rdata <= m_rdata;
                    m_rready  <= 1'b0;
                    axi_done  <= 1'b1;
                    state     <= S_IDLE;
                end
            end

            //------------------------------------------------------------
            // Write: AW and W handshakes (can complete independently)
            S_WR_AW: begin
                if (m_awready) m_awvalid <= 1'b0;
                if (m_wready)  m_wvalid  <= 1'b0;
                // Advance when both are either handshaked this cycle or already done
                if ((!m_awvalid || m_awready) && (!m_wvalid || m_wready)) begin
                    m_bready <= 1'b1;
                    state    <= S_WR_B;
                end
            end

            // Write: B handshake
            S_WR_B: begin
                if (m_bvalid) begin
                    m_bready <= 1'b0;
                    axi_done <= 1'b1;
                    state    <= S_IDLE;
                end
            end

            default: state <= S_IDLE;
            endcase
        end
    end

endmodule