// Lossy channel, 1-cycle latency each way.
// Drops via force_drop_* (directed tests) or pseudo-random loss_rate/16 (LFSR).
module channel #(parameter DATA_W = 8) (
    input  wire              clk,
    input  wire              rst_n,
    input  wire [3:0]        loss_rate,       // 0..15 out of 16
    input  wire              force_drop_fwd,
    input  wire              force_drop_rev,
    // sender -> receiver
    input  wire              fwd_valid_in,
    input  wire              fwd_seq_in,
    input  wire [DATA_W-1:0] fwd_data_in,
    output reg               fwd_valid_out,
    output reg               fwd_seq_out,
    output reg  [DATA_W-1:0] fwd_data_out,
    // receiver -> sender
    input  wire              rev_valid_in,
    input  wire              rev_seq_in,
    output reg               rev_valid_out,
    output reg               rev_seq_out
);
    reg [15:0] lfsr_f, lfsr_r;

    wire drop_f = force_drop_fwd | (lfsr_f[3:0] < loss_rate);
    wire drop_r = force_drop_rev | (lfsr_r[3:0] < loss_rate);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            lfsr_f        <= 16'hACE1;
            lfsr_r        <= 16'hB5C3;
            fwd_valid_out <= 1'b0;
            fwd_seq_out   <= 1'b0;
            fwd_data_out  <= {DATA_W{1'b0}};
            rev_valid_out <= 1'b0;
            rev_seq_out   <= 1'b0;
        end else begin
            lfsr_f <= {lfsr_f[14:0], lfsr_f[15] ^ lfsr_f[13] ^ lfsr_f[12] ^ lfsr_f[10]};
            lfsr_r <= {lfsr_r[14:0], lfsr_r[15] ^ lfsr_r[13] ^ lfsr_r[12] ^ lfsr_r[10]};

            fwd_valid_out <= fwd_valid_in & ~drop_f;
            fwd_seq_out   <= fwd_seq_in;
            fwd_data_out  <= fwd_data_in;

            rev_valid_out <= rev_valid_in & ~drop_r;
            rev_seq_out   <= rev_seq_in;
        end
    end
endmodule
