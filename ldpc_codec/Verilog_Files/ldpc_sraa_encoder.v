`default_nettype none

module ldpc_sraa_encoder (
    input  wire        clk,
    input  wire        rst,
    input  wire        start,
    input  wire [7:0]  msg_in,
    input  wire        msg_valid,
    output reg  [7:0]  code_out,
    output reg         code_valid,
    output reg         done
);
    // Frozen configuration: P=8, KB=2, NB=2
    localparam [2:0] S_IDLE = 3'd0, S_LOAD = 3'd1, S_COMP = 3'd2,
                     S_OUT  = 3'd3, S_FIN  = 3'd4;

    // Base rows packed LSB-first:
    //   [7:0]   = A(0,0) = 0xA3
    //   [15:8]  = A(0,1) = 0xC3
    //   [23:16] = A(1,0) = 0x99
    //   [31:24] = A(1,1) = 0xE1
    localparam [31:0] GEN_ROWS = 32'hE199_C3A3;

    reg [2:0]  state;
    reg        ld_cnt;
    reg [2:0]  r_cnt;
    reg        j_cnt;
    reg        i_cnt;
    reg [1:0]  o_cnt;

    reg [15:0] msg_mem;
    reg [15:0] acc;
    reg [7:0]  gr;

    wire [1:0] blk_idx = {i_cnt, j_cnt};
    reg  [7:0] gen_base;
    always @(*) begin
        case (blk_idx)
            2'd0:    gen_base = GEN_ROWS[7:0];
            2'd1:    gen_base = GEN_ROWS[15:8];
            2'd2:    gen_base = GEN_ROWS[23:16];
            default: gen_base = GEN_ROWS[31:24];
        endcase
    end

    wire [7:0] row_val = (r_cnt == 3'd0) ? gen_base : gr;
    wire       msg_bit = msg_mem[{i_cnt, r_cnt}];
    wire [7:0] and_out = row_val & {8{msg_bit}};
    wire [7:0] gr_next = {row_val[0], row_val[7:1]};

    always @(posedge clk) begin
        if (rst) begin
            state      <= S_IDLE;
            code_valid <= 1'b0;
            done       <= 1'b0;
            code_out   <= 8'h00;
            ld_cnt     <= 1'b0;
            r_cnt      <= 3'd0;
            j_cnt      <= 1'b0;
            i_cnt      <= 1'b0;
            o_cnt      <= 2'd0;
            msg_mem    <= 16'h0000;
            acc        <= 16'h0000;
            gr         <= 8'h00;
        end else begin
            case (state)
            S_IDLE: begin
                code_valid <= 1'b0;
                done       <= 1'b0;
                if (start) begin
                    ld_cnt <= 1'b0;
                    acc    <= 16'h0000;
                    i_cnt  <= 1'b0;
                    j_cnt  <= 1'b0;
                    r_cnt  <= 3'd0;
                    o_cnt  <= 2'd0;
                    state  <= S_LOAD;
                end
            end
            S_LOAD: begin
                if (msg_valid) begin
                    if (ld_cnt == 1'b0) msg_mem[7:0]  <= msg_in;
                    else                msg_mem[15:8] <= msg_in;
                    if (ld_cnt == 1'b1) begin
                        ld_cnt <= 1'b0;
                        r_cnt  <= 3'd0;
                        j_cnt  <= 1'b0;
                        i_cnt  <= 1'b0;
                        state  <= S_COMP;
                    end else begin
                        ld_cnt <= 1'b1;
                    end
                end
            end
            S_COMP: begin
                case (j_cnt)
                    1'b0: acc[7:0]  <= acc[7:0]  ^ and_out;
                    1'b1: acc[15:8] <= acc[15:8] ^ and_out;
                endcase
                gr <= gr_next;
                if (r_cnt == 3'd7) begin
                    r_cnt <= 3'd0;
                    if (j_cnt == 1'b1) begin
                        j_cnt <= 1'b0;
                        if (i_cnt == 1'b1) begin
                            i_cnt <= 1'b0;
                            o_cnt <= 2'd0;
                            state <= S_OUT;
                        end else begin
                            i_cnt <= 1'b1;
                        end
                    end else begin
                        j_cnt <= 1'b1;
                    end
                end else begin
                    r_cnt <= r_cnt + 1'b1;
                end
            end
            S_OUT: begin
                code_valid <= 1'b1;
                case (o_cnt)
                    2'd0: code_out <= msg_mem[7:0];
                    2'd1: code_out <= msg_mem[15:8];
                    2'd2: code_out <= acc[7:0];
                    2'd3: code_out <= acc[15:8];
                endcase
                if (o_cnt == 2'd3) begin
                    o_cnt <= 2'd0;
                    state <= S_FIN;
                end else begin
                    o_cnt <= o_cnt + 1'b1;
                end
            end
            S_FIN: begin
                code_valid <= 1'b0;
                done       <= 1'b1;
                state      <= S_IDLE;
            end
            default: state <= S_IDLE;
            endcase
        end
    end
endmodule

`default_nettype wire