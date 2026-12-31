
`timescale 1ns / 1ps

module packet_framer (
    input  wire       clk,
    input  wire       rst,
    input  wire       enable,
    input  wire [7:0] data_in,

    output reg  [7:0] framed_data,
    output reg        valid
);

    // FSM states
    localparam IDLE = 2'b00;
    localparam SOF  = 2'b01;
    localparam DATA = 2'b10;
    localparam EOF  = 2'b11;

    reg [1:0] state, next_state;

    // Sequential state register
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= IDLE;
        else
            state <= next_state;
    end

    // Next-state logic
    always @(*) begin
        next_state = state;

        case (state)
            IDLE: begin
                if (enable)
                    next_state = SOF;
            end

            SOF:  next_state = DATA;
            DATA: next_state = EOF;
            EOF:  next_state = IDLE;

            default: next_state = IDLE;
        endcase
    end

    // Combinational output logic
    always @(*) begin
        framed_data = 8'h00;
        valid       = 1'b0;

        case (state)
            IDLE: begin
                framed_data = 8'h00;
                valid       = 1'b0;
            end

            SOF: begin
                framed_data = 8'hFE;
                valid       = 1'b1;
            end

            DATA: begin
                framed_data = data_in;
                valid       = 1'b1;
            end

            EOF: begin
                framed_data = 8'hFF;
                valid       = 1'b1;
            end

            default: begin
                framed_data = 8'h00;
                valid       = 1'b0;
            end
        endcase
    end

endmodule
