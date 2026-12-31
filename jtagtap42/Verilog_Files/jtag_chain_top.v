`timescale 1ns/1ps

// Two-device JTAG serial scan-chain top module.
// Connects two jtag_tap_controller instances in series:
//   External TDI -> u_dev0 -> chain_tdo_0_1 -> u_dev1 -> External TDO
// Both devices share common TCK, TMS, and TRST_N lines.
module jtag_chain_top #(
    parameter IR_WIDTH=4,
    parameter [IR_WIDTH-1:0] DEV0_IDCODE_INST={{(IR_WIDTH-1){1'b0}}, 1'b1},
    parameter [IR_WIDTH-1:0] DEV1_IDCODE_INST={{(IR_WIDTH-1){1'b0}}, 1'b1},
    parameter [31:0] DEV0_IDCODE=32'h12345679,
    parameter [31:0] DEV1_IDCODE=32'h2468ACE1
)(
    input wire TCK,
    input wire TMS,
    input wire TDI,
    input wire TRST_N,
    output wire TDO,
    output wire TDO_EN
);

    wire chain_tdo_0_1;

    // First device in the serial chain (closest to external TDI)
    jtag_tap_controller #(
        .IR_WIDTH(IR_WIDTH),
        .IDCODE_INST(DEV0_IDCODE_INST),
        .IDCODE_VAL(DEV0_IDCODE)
    ) u_dev0(
        .TCK(TCK),
        .TMS(TMS),
        .TDI(TDI),
        .TRST_N(TRST_N),
        .TDO(chain_tdo_0_1),
        .TDO_EN(),
        .TAP_STATE_DEBUG(),
        .ACTIVE_IR_DEBUG()
    );

    // Second device in the serial chain (closest to external TDO)
    jtag_tap_controller #(
        .IR_WIDTH(IR_WIDTH),
        .IDCODE_INST(DEV1_IDCODE_INST),
        .IDCODE_VAL(DEV1_IDCODE)
    ) u_dev1(
        .TCK(TCK),
        .TMS(TMS),
        .TDI(chain_tdo_0_1),
        .TRST_N(TRST_N),
        .TDO(TDO),
        .TDO_EN(TDO_EN),
        .TAP_STATE_DEBUG(),
        .ACTIVE_IR_DEBUG()
    );

endmodule
