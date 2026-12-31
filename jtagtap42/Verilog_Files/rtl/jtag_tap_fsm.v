`timescale 1ns/1ps

// 16-state IEEE 1149.1 JTAG TAP Controller Finite State Machine.
// State transitions occur on the rising edge of TCK based on TMS, with
// optional active-low asynchronous reset via TRST_N.
module jtag_tap_fsm(
    input wire TCK,
    input wire TMS,
    input wire TRST_N,
    output reg [3:0] tap_state,
    output wire tlr_reset,
    output wire tlr_next,
    output wire capture_dr,
    output wire shift_dr,
    output wire update_dr,
    output wire capture_ir,
    output wire shift_ir,
    output wire update_ir
);

    // Explicit 4-bit encoding for all 16 TAP FSM states
    localparam [3:0] TEST_LOGIC_RESET=4'd0;
    localparam [3:0] RUN_TEST_IDLE=4'd1;
    localparam [3:0] SELECT_DR_SCAN=4'd2;
    localparam [3:0] CAPTURE_DR=4'd3;
    localparam [3:0] SHIFT_DR=4'd4;
    localparam [3:0] EXIT1_DR=4'd5;
    localparam [3:0] PAUSE_DR=4'd6;
    localparam [3:0] EXIT2_DR=4'd7;
    localparam [3:0] UPDATE_DR=4'd8;
    localparam [3:0] SELECT_IR_SCAN=4'd9;
    localparam [3:0] CAPTURE_IR=4'd10;
    localparam [3:0] SHIFT_IR=4'd11;
    localparam [3:0] EXIT1_IR=4'd12;
    localparam [3:0] PAUSE_IR=4'd13;
    localparam [3:0] EXIT2_IR=4'd14;
    localparam [3:0] UPDATE_IR=4'd15;

    reg [3:0] next_state;

    // Next-state combinational logic following IEEE 1149.1 TAP state diagram
    always @(*) begin
        case (tap_state)
            TEST_LOGIC_RESET: next_state=TMS?TEST_LOGIC_RESET:RUN_TEST_IDLE;
            RUN_TEST_IDLE: next_state=TMS?SELECT_DR_SCAN:RUN_TEST_IDLE;
            SELECT_DR_SCAN: next_state=TMS?SELECT_IR_SCAN:CAPTURE_DR;
            CAPTURE_DR: next_state=TMS?EXIT1_DR:SHIFT_DR;
            SHIFT_DR: next_state=TMS?EXIT1_DR:SHIFT_DR;
            EXIT1_DR: next_state=TMS?UPDATE_DR:PAUSE_DR;
            PAUSE_DR: next_state=TMS?EXIT2_DR:PAUSE_DR;
            EXIT2_DR: next_state=TMS?UPDATE_DR:SHIFT_DR;
            UPDATE_DR: next_state=TMS?SELECT_DR_SCAN:RUN_TEST_IDLE;
            SELECT_IR_SCAN: next_state=TMS?TEST_LOGIC_RESET:CAPTURE_IR;
            CAPTURE_IR: next_state=TMS?EXIT1_IR:SHIFT_IR;
            SHIFT_IR: next_state=TMS?EXIT1_IR:SHIFT_IR;
            EXIT1_IR: next_state=TMS?UPDATE_IR:PAUSE_IR;
            PAUSE_IR: next_state=TMS?EXIT2_IR:PAUSE_IR;
            EXIT2_IR: next_state=TMS?UPDATE_IR:SHIFT_IR;
            UPDATE_IR: next_state=TMS?SELECT_DR_SCAN:RUN_TEST_IDLE;
            default: next_state=TEST_LOGIC_RESET;
        endcase
    end

    // Rising-edge state register with active-low asynchronous TRST_N
    always @(posedge TCK or negedge TRST_N) begin
        if (!TRST_N) begin
            tap_state<=TEST_LOGIC_RESET;
        end else begin
            tap_state<=next_state;
        end
    end

    // Decoded state control outputs
    assign tlr_reset=(tap_state==TEST_LOGIC_RESET);
    assign tlr_next=(next_state==TEST_LOGIC_RESET);
    assign capture_dr=(tap_state==CAPTURE_DR);
    assign shift_dr=(tap_state==SHIFT_DR);
    assign update_dr=(tap_state==UPDATE_DR);
    assign capture_ir=(tap_state==CAPTURE_IR);
    assign shift_ir=(tap_state==SHIFT_IR);
    assign update_ir=(tap_state==UPDATE_IR);

endmodule
