// Stop-and-Wait receiver: deliver in-order frames, ACK every frame (duplicates too).
module receiver #(parameter DATA_W = 8) (
    input  wire              clk,
    input  wire              rst_n,
    input  wire              frame_valid,
    input  wire              frame_seq,
    input  wire [DATA_W-1:0] frame_data,
    output reg  [DATA_W-1:0] data_out,
    output reg               data_valid,   // 1-cycle pulse per newly delivered word
    output reg               ack_valid,
    output reg               ack_seq
);
    reg expected_seq;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            expected_seq <= 1'b0;
            data_out     <= {DATA_W{1'b0}};
            data_valid   <= 1'b0;
            ack_valid    <= 1'b0;
            ack_seq      <= 1'b0;
        end else begin
            data_valid <= 1'b0;
            ack_valid  <= 1'b0;
            if (frame_valid) begin
                ack_valid <= 1'b1;
                ack_seq   <= frame_seq;
                if (frame_seq == expected_seq) begin
                    data_out     <= frame_data;
                    data_valid   <= 1'b1;
                    expected_seq <= ~expected_seq;
                end                           // else: duplicate, re-ACK only
            end
        end
    end
endmodule
