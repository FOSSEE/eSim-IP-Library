`timescale 1ns/1ps

// Reusable JTAG TAP Controller supporting:
// - Full 16-state TAP FSM (via jtag_tap_fsm)
// - Parameterized Instruction Register (default 4 bits, Capture-IR = ...01)
// - Separate active instruction register & instruction decoder
// - 1-bit BYPASS data register (all-ones instruction, plus unsupported fallback)
// - 32-bit parameterized IDCODE data register (configurable instruction encoding)
// - IEEE 1149.1 falling-edge TDO and TDO_EN timing
module jtag_tap_controller #(
    parameter IR_WIDTH=4,
    parameter [IR_WIDTH-1:0] IDCODE_INST={{(IR_WIDTH-1){1'b0}}, 1'b1},
    parameter [31:0] IDCODE_VAL=32'h12345679
)(
    input wire TCK,
    input wire TMS,
    input wire TDI,
    input wire TRST_N,
    output wire TDO,
    output wire TDO_EN,
    output wire [3:0] TAP_STATE_DEBUG,
    output wire [IR_WIDTH-1:0] ACTIVE_IR_DEBUG
);

    // Standard all-ones BYPASS opcode and IEEE 1149.1 Capture-IR (...01) pattern
    localparam [IR_WIDTH-1:0] BYPASS_INST={IR_WIDTH{1'b1}};
    localparam [IR_WIDTH-1:0] CAPTURE_IR_PATTERN={{(IR_WIDTH-1){1'b0}}, 1'b1};

    localparam DR_SEL_BYPASS=1'b0;
    localparam DR_SEL_IDCODE=1'b1;

    // TAP FSM control signals
    wire [3:0] tap_state;
    wire tlr_next;
    wire capture_dr;
    wire shift_dr;
    wire capture_ir;
    wire shift_ir;
    wire update_ir;

    // Instruction and Data Registers
    reg [IR_WIDTH-1:0] ir_shift_reg;
    reg [IR_WIDTH-1:0] active_ir;
    reg bypass_reg;
    reg [31:0] idcode_reg;

    // Instruction decoder and DR TDO mux
    reg dr_select;
    wire dr_shift_out;

    // Falling-edge TDO output registers
    reg tdo_reg;
    reg tdo_en_reg;

    jtag_tap_fsm u_jtag_tap_fsm(
        .TCK(TCK),
        .TMS(TMS),
        .TRST_N(TRST_N),
        .tap_state(tap_state),
        .tlr_reset(),
        .tlr_next(tlr_next),
        .capture_dr(capture_dr),
        .shift_dr(shift_dr),
        .update_dr(),
        .capture_ir(capture_ir),
        .shift_ir(shift_ir),
        .update_ir(update_ir)
    );

    // Instruction Register: separate shift register and latched active instruction
    always @(posedge TCK or negedge TRST_N) begin
        if (!TRST_N) begin
            ir_shift_reg<=CAPTURE_IR_PATTERN;
            active_ir<=IDCODE_INST;
        end else if (tlr_next) begin
            ir_shift_reg<=CAPTURE_IR_PATTERN;
            active_ir<=IDCODE_INST;
        end else begin
            if (capture_ir) begin
                ir_shift_reg<=CAPTURE_IR_PATTERN;
            end else if (shift_ir) begin
                ir_shift_reg<={TDI, ir_shift_reg[IR_WIDTH-1:1]};
            end

            if (update_ir) begin
                active_ir<=ir_shift_reg;
            end
        end
    end

    // Instruction decoder: map active_ir to target DR; unknown opcodes default to BYPASS
    always @(*) begin
        case (active_ir)
            IDCODE_INST: dr_select=DR_SEL_IDCODE;
            BYPASS_INST: dr_select=DR_SEL_BYPASS;
            default: dr_select=DR_SEL_BYPASS;
        endcase
    end

    // Data Registers: 1-bit BYPASS (captures 0) and 32-bit IDCODE (captures IDCODE_VAL)
    always @(posedge TCK or negedge TRST_N) begin
        if (!TRST_N) begin
            bypass_reg<=1'b0;
            idcode_reg<=IDCODE_VAL;
        end else if (tlr_next) begin
            bypass_reg<=1'b0;
            idcode_reg<=IDCODE_VAL;
        end else begin
            if (capture_dr) begin
                if (dr_select==DR_SEL_BYPASS) begin
                    bypass_reg<=1'b0;
                end else begin
                    idcode_reg<=IDCODE_VAL;
                end
            end else if (shift_dr) begin
                if (dr_select==DR_SEL_BYPASS) begin
                    bypass_reg<=TDI;
                end else begin
                    idcode_reg<={TDI, idcode_reg[31:1]};
                end
            end
        end
    end

    assign dr_shift_out=(dr_select==DR_SEL_IDCODE)?idcode_reg[0]:bypass_reg;

    // TDO and TDO_EN update on falling TCK edge; TDO is active only in SHIFT_IR / SHIFT_DR
    always @(negedge TCK or negedge TRST_N) begin
        if (!TRST_N) begin
            tdo_reg<=1'b0;
            tdo_en_reg<=1'b0;
        end else if (shift_ir) begin
            tdo_reg<=ir_shift_reg[0];
            tdo_en_reg<=1'b1;
        end else if (shift_dr) begin
            tdo_reg<=dr_shift_out;
            tdo_en_reg<=1'b1;
        end else begin
            tdo_reg<=1'b0;
            tdo_en_reg<=1'b0;
        end
    end

    assign TDO=tdo_reg;
    assign TDO_EN=tdo_en_reg;
    assign TAP_STATE_DEBUG=tap_state;
    assign ACTIVE_IR_DEBUG=active_ir;

endmodule
