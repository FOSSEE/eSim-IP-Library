// RPN stack calculator - NgVeri-friendly version
// Fixed 16-bit data, 8-entry stack. No parameters, no signed ports, and every
// port width is a plain number, so eSim's NgVeri parser can read it.
// Ops: 0 NOP, 1 PUSH, 2 ADD, 3 SUB (nos-tos), 4 MUL, 5 DUP, 6 SWAP, 7 DROP, 8 CLEAR
module rpn_stack_calc (
    input clk,
    input rst,
    input start,
    input [3:0] op,
    input [15:0] data_in,
    output [15:0] tos,
    output [15:0] nos,
    output reg [3:0] count,
    output reg done,
    output reg err_overflow,
    output reg err_underflow,
    output reg err_arith
);

    localparam OP_PUSH  = 4'd1;
    localparam OP_ADD   = 4'd2;
    localparam OP_SUB   = 4'd3;
    localparam OP_MUL   = 4'd4;
    localparam OP_DUP   = 4'd5;
    localparam OP_SWAP  = 4'd6;
    localparam OP_DROP  = 4'd7;
    localparam OP_CLEAR = 4'd8;

    reg [15:0] stack [0:7];

    // 3-bit indexes wrap correctly: count=8 -> top index 7, next index 6
    wire [2:0] wi = count[2:0];                  // next free slot
    wire [2:0] ti = count[2:0] - 3'd1;           // top of stack slot
    wire [2:0] ni = count[2:0] - 3'd2;           // next-on-stack slot

    assign tos = (count >= 4'd1) ? stack[ti] : 16'd0;
    assign nos = (count >= 4'd2) ? stack[ni] : 16'd0;

    // ALU (signed arithmetic done on explicitly sign-extended values)
    wire signed [15:0] sa = nos;
    wire signed [15:0] sb = tos;
    wire signed [16:0] sum  = {sa[15], sa} + {sb[15], sb};
    wire signed [16:0] diff = {sa[15], sa} - {sb[15], sb};
    wire signed [31:0] prod = sa * sb;
    wire [16:0] ptop = prod[31:15];

    reg [15:0] alu_res;
    reg        alu_ovf;

    always @* begin
        alu_res = 16'd0;
        alu_ovf = 1'b0;
        case (op)
            OP_ADD: begin
                alu_res = sum[15:0];
                alu_ovf = (sum[16] != sum[15]);
            end
            OP_SUB: begin
                alu_res = diff[15:0];
                alu_ovf = (diff[16] != diff[15]);
            end
            OP_MUL: begin
                alu_res = prod[15:0];
                alu_ovf = ~((&ptop) | ~(|ptop));
            end
            default: begin
                alu_res = 16'd0;
                alu_ovf = 1'b0;
            end
        endcase
    end

    always @(posedge clk) begin
        if (rst) begin
            count         <= 4'd0;
            done          <= 1'b0;
            err_overflow  <= 1'b0;
            err_underflow <= 1'b0;
            err_arith     <= 1'b0;
        end else begin
            done          <= 1'b0;
            err_overflow  <= 1'b0;
            err_underflow <= 1'b0;
            err_arith     <= 1'b0;

            if (start) begin
                case (op)
                    OP_PUSH: begin
                        if (count == 4'd8) err_overflow <= 1'b1;
                        else begin
                            stack[wi] <= data_in;
                            count     <= count + 4'd1;
                            done      <= 1'b1;
                        end
                    end

                    OP_ADD, OP_SUB, OP_MUL: begin
                        if (count < 4'd2) err_underflow <= 1'b1;
                        else begin
                            stack[ni] <= alu_res;
                            count     <= count - 4'd1;
                            done      <= 1'b1;
                            err_arith <= alu_ovf;
                        end
                    end

                    OP_DUP: begin
                        if (count == 4'd0)      err_underflow <= 1'b1;
                        else if (count == 4'd8) err_overflow  <= 1'b1;
                        else begin
                            stack[wi] <= stack[ti];
                            count     <= count + 4'd1;
                            done      <= 1'b1;
                        end
                    end

                    OP_SWAP: begin
                        if (count < 4'd2) err_underflow <= 1'b1;
                        else begin
                            stack[ti] <= stack[ni];
                            stack[ni] <= stack[ti];
                            done      <= 1'b1;
                        end
                    end

                    OP_DROP: begin
                        if (count == 4'd0) err_underflow <= 1'b1;
                        else begin
                            count <= count - 4'd1;
                            done  <= 1'b1;
                        end
                    end

                    OP_CLEAR: begin
                        count <= 4'd0;
                        done  <= 1'b1;
                    end

                    default: begin
                        count <= count;
                    end
                endcase
            end
        end
    end
endmodule
