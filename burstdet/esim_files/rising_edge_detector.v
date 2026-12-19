// Generates a one-clock-cycle pulse when a rising edge occurs on signal_in.
module rising_edge_detector (
    input wire clk,
    input wire reset_n,
    input wire signal_in,
    output wire rising_edge
);

    reg prev_signal;

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            prev_signal<=1'b0;
        end else begin
            prev_signal<=signal_in;
        end
    end

    assign rising_edge=signal_in&~prev_signal;

endmodule
