// Two-flip-flop synchronizer for bringing asynchronous pulse_in into the clk domain.
module pulse_synchronizer (
    input wire clk,
    input wire reset_n,
    input wire pulse_in,
    output wire pulse_sync
);

    reg sync_ff1;
    reg sync_ff2;

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            sync_ff1<=1'b0;
            sync_ff2<=1'b0;
        end else begin
            sync_ff1<=pulse_in;
            sync_ff2<=sync_ff1;
        end
    end

    assign pulse_sync=sync_ff2;

endmodule
