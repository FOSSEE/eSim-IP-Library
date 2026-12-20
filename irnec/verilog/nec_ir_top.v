//==============================================================
// File    : nec_ir_top.v
// Module  : nec_ir_top
// Purpose : NEC IR controller loop-back top level
//           (nec_ir_tx -> nec_ir_rx) for eSim / NgVeri.
//==============================================================
module nec_ir_top (
    input        clk,
    input        rst,
    input        start,
    input        repeat_req,
    input  [7:0] tx_addr,
    input  [7:0] tx_cmd,

    output       ir_out,       // modulated 38 kHz output
    output       tx_busy,
    output       tx_done,

    output [7:0] rx_addr,
    output [7:0] rx_cmd,
    output       rx_valid,
    output       rx_repeat,
    output       rx_error
);
    wire ir_env;

    nec_ir_tx #(.UNIT_CLKS(8), .CARRIER_HALF(2)) u_tx (
        .clk(clk), .rst(rst),
        .start(start), .repeat_req(repeat_req),
        .addr(tx_addr), .cmd(tx_cmd),
        .ir_env(ir_env), .ir_out(ir_out),
        .busy(tx_busy), .done(tx_done)
    );

    nec_ir_rx #(.UNIT_CLKS(8), .INVERT_INPUT(0)) u_rx (
        .clk(clk), .rst(rst),
        .ir_in(ir_env),
        .addr(rx_addr), .cmd(rx_cmd),
        .data_valid(rx_valid), .repeat_flag(rx_repeat), .error(rx_error)
    );
endmodule
