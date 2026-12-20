// ============================================================
// chacha20_core.v  (NgVeri-friendly version)
// ChaCha20 block function core (RFC 8439, section 2.3)
//
// Same behaviour and ports as before, but no signal is wider than
// 32 bits: the 512-bit state is held in sixteen 32-bit registers.
//
//   wr_addr 0..7   : key words  (little-endian 32-bit words)
//   wr_addr 8      : block counter
//   wr_addr 9..11  : nonce words
//   rd_addr 0..15  : keystream block words (valid when done = 1)
//
// Usage: write key/counter/nonce -> pulse start -> wait for done
//        -> read 16 words through rd_addr / rd_data.
// Latency: 1 (load) + 20 (rounds) + 1 (final add) clock cycles.
// ============================================================
module chacha20_core (
    input        clk,
    input        rst,
    input        wr_en,
    input  [3:0]  wr_addr,
    input  [31:0] wr_data,
    input        start,
    input  [3:0]  rd_addr,
    output reg [31:0] rd_data,
    output reg   busy,
    output reg   done
);
    // ---------------- configuration registers ----------------
    reg [31:0] key0, key1, key2, key3, key4, key5, key6, key7;
    reg [31:0] counter;
    reg [31:0] nonce0, nonce1, nonce2;

    always @(posedge clk) begin
        if (rst) begin
            key0 <= 32'd0; key1 <= 32'd0; key2 <= 32'd0; key3 <= 32'd0;
            key4 <= 32'd0; key5 <= 32'd0; key6 <= 32'd0; key7 <= 32'd0;
            counter <= 32'd0;
            nonce0 <= 32'd0; nonce1 <= 32'd0; nonce2 <= 32'd0;
        end else if (wr_en && !busy) begin
            case (wr_addr)
                4'd0 : key0    <= wr_data;
                4'd1 : key1    <= wr_data;
                4'd2 : key2    <= wr_data;
                4'd3 : key3    <= wr_data;
                4'd4 : key4    <= wr_data;
                4'd5 : key5    <= wr_data;
                4'd6 : key6    <= wr_data;
                4'd7 : key7    <= wr_data;
                4'd8 : counter <= wr_data;
                4'd9 : nonce0  <= wr_data;
                4'd10: nonce1  <= wr_data;
                4'd11: nonce2  <= wr_data;
                default: ;
            endcase
        end
    end

    // ---------------- working state (16 x 32 bit) ----------------

    reg [31:0] s0, s1, s2, s3, s4, s5, s6, s7, s8, s9, s10, s11, s12, s13, s14, s15;
    reg [31:0] o0, o1, o2, o3, o4, o5, o6, o7, o8, o9, o10, o11, o12, o13, o14, o15;   // keystream block
    reg [4:0]  round;      // 0..19
    reg [1:0]  fsm;        // 0 = idle, 1 = run, 2 = final

    wire diag = round[0];  // even = column round, odd = diagonal round

    // ---------------- initial state words ----------------
    // words 0..3 constants, 4..7 key0..3, 8..11 key4..7,
    // word 12 counter, words 13..15 nonce

    wire [31:0] i0 = 32'h61707865;
    wire [31:0] i1 = 32'h3320646e;
    wire [31:0] i2 = 32'h79622d32;
    wire [31:0] i3 = 32'h6b206574;
    wire [31:0] i4 = key0;
    wire [31:0] i5 = key1;
    wire [31:0] i6 = key2;
    wire [31:0] i7 = key3;
    wire [31:0] i8 = key4;
    wire [31:0] i9 = key5;
    wire [31:0] i10 = key6;
    wire [31:0] i11 = key7;
    wire [31:0] i12 = counter;
    wire [31:0] i13 = nonce0;
    wire [31:0] i14 = nonce1;
    wire [31:0] i15 = nonce2;

    // ---------------- four parallel quarter rounds ----------------
    wire [31:0] qa0, qb0, qc0, qd0;
    wire [31:0] qa1, qb1, qc1, qd1;
    wire [31:0] qa2, qb2, qc2, qd2;
    wire [31:0] qa3, qb3, qc3, qd3;

    chacha20_qr qr0 (.a_in(s0), .b_in(diag ? s5 : s4), .c_in(diag ? s10 : s8), .d_in(diag ? s15 : s12),
                     .a_out(qa0), .b_out(qb0), .c_out(qc0), .d_out(qd0));
    chacha20_qr qr1 (.a_in(s1), .b_in(diag ? s6 : s5), .c_in(diag ? s11 : s9), .d_in(diag ? s12 : s13),
                     .a_out(qa1), .b_out(qb1), .c_out(qc1), .d_out(qd1));
    chacha20_qr qr2 (.a_in(s2), .b_in(diag ? s7 : s6), .c_in(diag ? s8 : s10), .d_in(diag ? s13 : s14),
                     .a_out(qa2), .b_out(qb2), .c_out(qc2), .d_out(qd2));
    chacha20_qr qr3 (.a_in(s3), .b_in(diag ? s4 : s7), .c_in(diag ? s9 : s11), .d_in(diag ? s14 : s15),
                     .a_out(qa3), .b_out(qb3), .c_out(qc3), .d_out(qd3));

    // ---------------- control FSM ----------------
    always @(posedge clk) begin
        if (rst) begin
            fsm   <= 2'd0;
            busy  <= 1'b0;
            done  <= 1'b0;
            round <= 5'd0;
            s0 <= 32'd0; o0 <= 32'd0;
            s1 <= 32'd0; o1 <= 32'd0;
            s2 <= 32'd0; o2 <= 32'd0;
            s3 <= 32'd0; o3 <= 32'd0;
            s4 <= 32'd0; o4 <= 32'd0;
            s5 <= 32'd0; o5 <= 32'd0;
            s6 <= 32'd0; o6 <= 32'd0;
            s7 <= 32'd0; o7 <= 32'd0;
            s8 <= 32'd0; o8 <= 32'd0;
            s9 <= 32'd0; o9 <= 32'd0;
            s10 <= 32'd0; o10 <= 32'd0;
            s11 <= 32'd0; o11 <= 32'd0;
            s12 <= 32'd0; o12 <= 32'd0;
            s13 <= 32'd0; o13 <= 32'd0;
            s14 <= 32'd0; o14 <= 32'd0;
            s15 <= 32'd0; o15 <= 32'd0;
        end else begin
            case (fsm)
                2'd0: begin
                    if (start) begin
                        s0 <= i0;
                        s1 <= i1;
                        s2 <= i2;
                        s3 <= i3;
                        s4 <= i4;
                        s5 <= i5;
                        s6 <= i6;
                        s7 <= i7;
                        s8 <= i8;
                        s9 <= i9;
                        s10 <= i10;
                        s11 <= i11;
                        s12 <= i12;
                        s13 <= i13;
                        s14 <= i14;
                        s15 <= i15;
                        round <= 5'd0;
                        busy  <= 1'b1;
                        done  <= 1'b0;
                        fsm   <= 2'd1;
                    end
                end
                2'd1: begin
                    s0 <= qa0;
                    s1 <= qa1;
                    s2 <= qa2;
                    s3 <= qa3;
                    s4 <= diag ? qb3 : qb0;
                    s5 <= diag ? qb0 : qb1;
                    s6 <= diag ? qb1 : qb2;
                    s7 <= diag ? qb2 : qb3;
                    s8 <= diag ? qc2 : qc0;
                    s9 <= diag ? qc3 : qc1;
                    s10 <= diag ? qc0 : qc2;
                    s11 <= diag ? qc1 : qc3;
                    s12 <= diag ? qd1 : qd0;
                    s13 <= diag ? qd2 : qd1;
                    s14 <= diag ? qd3 : qd2;
                    s15 <= diag ? qd0 : qd3;
                    round <= round + 5'd1;
                    if (round == 5'd19)
                        fsm <= 2'd2;
                end
                2'd2: begin
                    o0 <= s0 + i0;
                    o1 <= s1 + i1;
                    o2 <= s2 + i2;
                    o3 <= s3 + i3;
                    o4 <= s4 + i4;
                    o5 <= s5 + i5;
                    o6 <= s6 + i6;
                    o7 <= s7 + i7;
                    o8 <= s8 + i8;
                    o9 <= s9 + i9;
                    o10 <= s10 + i10;
                    o11 <= s11 + i11;
                    o12 <= s12 + i12;
                    o13 <= s13 + i13;
                    o14 <= s14 + i14;
                    o15 <= s15 + i15;
                    busy <= 1'b0;
                    done <= 1'b1;
                    fsm  <= 2'd0;
                end
                default: fsm <= 2'd0;
            endcase
        end
    end

    // ---------------- read port ----------------
    always @(*) begin
        case (rd_addr)
            4'd0: rd_data = o0;
            4'd1: rd_data = o1;
            4'd2: rd_data = o2;
            4'd3: rd_data = o3;
            4'd4: rd_data = o4;
            4'd5: rd_data = o5;
            4'd6: rd_data = o6;
            4'd7: rd_data = o7;
            4'd8: rd_data = o8;
            4'd9: rd_data = o9;
            4'd10: rd_data = o10;
            4'd11: rd_data = o11;
            4'd12: rd_data = o12;
            4'd13: rd_data = o13;
            4'd14: rd_data = o14;
            4'd15: rd_data = o15;
            default: rd_data = 32'd0;
        endcase
    end
endmodule
