//============================================================================
// pcie_cfg_space.v — 256-byte Type-0 config space (parameterized)
//
// Additions vs previous version:
//   - Identity fields are module parameters (Vendor ID, Device ID, Rev ID,
//     Class Code, Subsystem Vendor ID, Subsystem ID)
//   - Vendor-specific override registers at 0x40 / 0x44 / 0x48 let a host
//     change identity at runtime (non-spec convenience for simulation)
//   - 0x2C now returns Subsystem Vendor/ID from parameters
//
// Read-only enforcement is unchanged: registers not in the write case
// cannot be modified. Overrides are the only "escape hatch", and they
// require explicit config writes.
//============================================================================
module pcie_cfg_space #(
    parameter [15:0] VENDOR_ID        = 16'h1234,
    parameter [15:0] DEVICE_ID        = 16'h5678,
    parameter [7:0]  REV_ID           = 8'h01,
    parameter [23:0] CLASS_CODE       = 24'h00_0000,
    parameter [15:0] SUBSYS_VENDOR_ID = 16'h0000,
    parameter [15:0] SUBSYS_ID        = 16'h0000
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        cfg_wr_en,
    input  wire        cfg_rd_en,
    input  wire [7:0]  cfg_addr,
    input  wire [3:0]  cfg_be,
    input  wire [31:0] cfg_wr_data,
    output reg  [31:0] cfg_rd_data,
    output wire [31:0] bar0_value,
    output wire [15:0] command_reg
);

    // ---- writable field registers ----
    reg [15:0] command;
    reg [7:0]  cache_line;
    reg [7:0]  latency_timer;
    reg [15:0] bar0_upper;
    reg [7:0]  int_line;

    // ---- runtime override registers (0x40/0x44/0x48) ----
    reg [15:0] vendor_id_ovr;
    reg [15:0] device_id_ovr;
    reg [15:0] subsys_vendor_ovr;
    reg [15:0] subsys_id_ovr;

    assign command_reg = command;
    assign bar0_value  = {bar0_upper, 16'h0000};

    // ---- write path ----
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            command            <= 16'h0000;
            cache_line         <= 8'h00;
            latency_timer      <= 8'h00;
            bar0_upper         <= 16'h0000;
            int_line           <= 8'h00;
            vendor_id_ovr      <= 16'h0000;
            device_id_ovr      <= 16'h0000;
            subsys_vendor_ovr  <= 16'h0000;
            subsys_id_ovr      <= 16'h0000;
        end else if (cfg_wr_en) begin
            case (cfg_addr[7:2])
                6'h01: command        <= cfg_wr_data[15:0];
                6'h03: begin
                    cache_line    <= cfg_wr_data[7:0];
                    latency_timer <= cfg_wr_data[15:8];
                end
                6'h04: bar0_upper     <= cfg_wr_data[31:16];
                6'h0F: int_line       <= cfg_wr_data[7:0];
                // vendor-specific override capability
                6'h10: vendor_id_ovr     <= cfg_wr_data[15:0];     // 0x40
                6'h11: device_id_ovr     <= cfg_wr_data[15:0];     // 0x44
                6'h12: subsys_vendor_ovr <= cfg_wr_data[15:0];     // 0x48[15:0]
                6'h13: subsys_id_ovr     <= cfg_wr_data[15:0];     // 0x4C[15:0]
                default: ;
            endcase
        end
    end

    // ---- read path ----
    always @(*) begin
        if (!cfg_rd_en) begin
            cfg_rd_data = 32'h0000_0000;
        end else begin
            case (cfg_addr[7:2])
                6'h00: cfg_rd_data = {
                    (device_id_ovr != 16'h0) ? device_id_ovr : DEVICE_ID,
                    (vendor_id_ovr != 16'h0) ? vendor_id_ovr : VENDOR_ID
                };
                6'h01: cfg_rd_data = {16'h0000, command};
                6'h02: cfg_rd_data = {CLASS_CODE, REV_ID};
                6'h03: cfg_rd_data = {8'h00, 8'h00, latency_timer, cache_line};
                6'h04: cfg_rd_data = bar0_value;
                6'h0B: cfg_rd_data = {                       // 0x2C
                    (subsys_id_ovr     != 16'h0) ? subsys_id_ovr     : SUBSYS_ID,
                    (subsys_vendor_ovr != 16'h0) ? subsys_vendor_ovr : SUBSYS_VENDOR_ID
                };
                6'h0D: cfg_rd_data = 32'h0000_0000;           // 0x34 Capabilities
                6'h0F: cfg_rd_data = {8'h00, 8'h00, 8'h01, int_line};
                6'h10: cfg_rd_data = {16'h0, vendor_id_ovr};  // override readback
                6'h11: cfg_rd_data = {16'h0, device_id_ovr};
                6'h12: cfg_rd_data = {16'h0, subsys_vendor_ovr};
                6'h13: cfg_rd_data = {16'h0, subsys_id_ovr};
                default: cfg_rd_data = 32'h0000_0000;
            endcase
        end
    end

endmodule