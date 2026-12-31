`default_nettype none

module ldpc_decoder_simple (
    input  wire        clk,
    input  wire        rst,
    input  wire        start,
    input  wire [7:0]  data_in,
    input  wire        data_valid,
    output reg  [7:0]  data_out,
    output reg         data_out_valid,
    output reg         done
);
    // Frozen configuration: P=8, KB=2, NB=2, K=16, N=32, M=16

    // H rows (M=16 x N=32, one 32-bit word per row).
    // Row c is H[c][v] for v = 0..31, LSB = v=0.
    localparam [511:0] H_ROWS =
        {32'h8000C387, 32'h4000870F, 32'h20000F1E, 32'h10001E3C,
         32'h08003C78, 32'h040078F0, 32'h0200F0E1, 32'h0100E1C3,
         32'h00803347, 32'h0040668E, 32'h0020CC1D, 32'h0010993A,
         32'h00083374, 32'h000466E8, 32'h0002CCD1, 32'h000199A3};

    // H columns for info-bit positions v=0..15 (K=16 x M=16).
    // Column v is H[c][v] for c = 0..15, LSB = c=0.
    localparam [255:0] H_COLS =
        {16'hC333, 16'h8766, 16'h0FCC, 16'h1E99, 16'h3C33, 16'h7866, 16'hF0CC, 16'hE199,
         16'h8747, 16'h0F8E, 16'h1E1D, 16'h3C3A, 16'h7874, 16'hF0E8, 16'hE1D1, 16'hC3A3};

    localparam [2:0] S_IDLE = 3'd0, S_LOAD = 3'd1, S_SYN = 3'd2,
                     S_CORR = 3'd3, S_OUT  = 3'd4, S_DONE = 3'd5;

    reg [31:0] cw;
    reg [1:0]  load_cnt;
    reg [1:0]  out_cnt;
    reg [2:0]  state;

    // syndrome[c] = XOR over v of (H[c][v] & cw[v])
    wire [15:0] syndrome;
    genvar c;
    generate
        for (c = 0; c < 16; c = c + 1) begin : g_syn
            assign syndrome[c] = ^(H_ROWS[c*32 +: 32] & cw);
        end
    endgenerate

    // match[v] = (H_COLS[v] == syndrome)
    wire [15:0] match;
    genvar v;
    generate
        for (v = 0; v < 16; v = v + 1) begin : g_m
            assign match[v] = (H_COLS[v*16 +: 16] == syndrome);
        end
    endgenerate
    wire any_match = |match;

    // priority encoder: err_idx = highest-indexed match
    reg [3:0] err_idx;
    integer i;
    always @(*) begin
        err_idx = 4'd0;
        for (i = 0; i < 16; i = i + 1)
            if (match[i]) err_idx = i[3:0];
    end

    always @(posedge clk) begin
        if (rst) begin
            state          <= S_IDLE;
            done           <= 1'b0;
            data_out_valid <= 1'b0;
            data_out       <= 8'h00;
            load_cnt       <= 2'd0;
            out_cnt        <= 2'd0;
            cw             <= 32'd0;
        end else case (state)
            S_IDLE: begin
                done <= 1'b0;
                if (start) begin
                    load_cnt <= 2'd0;
                    out_cnt  <= 2'd0;
                    cw       <= 32'd0;
                    state    <= S_LOAD;
                end
            end
            S_LOAD: if (data_valid) begin
                cw[load_cnt*8 +: 8] <= data_in;
                if (load_cnt == 2'd3) state <= S_SYN;
                else                  load_cnt <= load_cnt + 1'b1;
            end
            S_SYN: begin
                if (any_match) state <= S_CORR;
                else           state <= S_OUT;
            end
            S_CORR: begin
                cw    <= cw ^ (32'd1 << err_idx);
                state <= S_OUT;
            end
            S_OUT: begin
                data_out_valid <= 1'b1;
                data_out       <= cw[out_cnt*8 +: 8];
                if (out_cnt == 2'd1) begin
                    out_cnt <= 2'd0;
                    state   <= S_DONE;
                end else begin
                    out_cnt <= out_cnt + 1'b1;
                end
            end
            S_DONE: begin
                data_out_valid <= 1'b0;
                done           <= 1'b1;
                state          <= S_IDLE;
            end
            default: state <= S_IDLE;
        endcase
    end
endmodule

`default_nettype wire