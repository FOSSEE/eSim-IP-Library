// Retransmission timer: start loads/restarts the count, stop cancels it.
// timeout is a one-cycle pulse TIMEOUT+1 cycles after start.
module timer #(parameter TIMEOUT = 10) (
    input  wire clk,
    input  wire rst_n,
    input  wire start,
    input  wire stop,
    output reg  timeout
);
    reg        running;
    reg [15:0] cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            running <= 1'b0;
            cnt     <= 16'd0;
            timeout <= 1'b0;
        end else begin
            timeout <= 1'b0;
            if (stop) begin
                running <= 1'b0;
                cnt     <= 16'd0;
            end else if (start) begin
                running <= 1'b1;
                cnt     <= 16'd0;
            end else if (running) begin
                if (cnt == TIMEOUT - 1) begin
                    timeout <= 1'b1;
                    running <= 1'b0;
                    cnt     <= 16'd0;
                end else
                    cnt <= cnt + 16'd1;
            end
        end
    end
endmodule
