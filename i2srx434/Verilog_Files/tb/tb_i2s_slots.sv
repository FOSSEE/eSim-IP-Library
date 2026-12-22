`timescale 1ns/1ps
module tb_i2s_slots;
    reg clk = 0, rst_n = 0, ws = 1, sd = 0;
    wire [15:0] left_sample, right_sample;
    wire left_valid, right_valid;

`ifdef TEST_RTL
    i2s_receiver dut (
`else
    i2srx434 dut (
`endif
        .bclk(clk), .rst_n(rst_n), .ws(ws), .sd(sd),
        .left_sample(left_sample), .right_sample(right_sample),
        .left_valid(left_valid), .right_valid(right_valid)
    );
    always #5 clk = ~clk;

    task send_slot(input integer clocks, input bit channel, input [15:0] sample);
        integer i;
        begin
            for (i = 0; i < clocks; i = i + 1) begin
                // WS changes one bit before the next MSB. Use nonzero padding.
                ws = (i == clocks - 1) ? !channel : channel;
                sd = (i < 16) ? sample[15-i] : 1'b1;
                @(negedge clk);
                if (i == 15) begin
                    if ({right_valid, left_valid} !== (channel ? 2'b10 : 2'b01))
                        $fatal(1, "Wrong channel or missing sample at %0d clocks", clocks);
                    if ((channel ? right_sample : left_sample) !== sample)
                        $fatal(1, "Incorrect sample at %0d clocks", clocks);
                end else if ({left_valid, right_valid} !== 2'b00)
                    $fatal(1, "Unexpected valid pulse at bit %0d", i);
            end
        end
    endtask

    task check_slots(input integer clocks);
        begin
            rst_n = 0;
            ws = 1;
            repeat (2) @(negedge clk);
            rst_n = 1;
            @(negedge clk);
            ws = 0;
            sd = 0;
            @(negedge clk);
            send_slot(clocks, 0, 16'hA55A);
            send_slot(clocks, 1, 16'h3CC3);
            send_slot(clocks, 0, 16'h8001);
            send_slot(clocks, 1, 16'h7FFE);
            send_slot(clocks, 0, 16'hFFFF);
            send_slot(clocks, 1, 16'h0000);
            $display("PASS I2S: six samples at %0d clocks per channel", clocks);
        end
    endtask

    initial begin
        check_slots(16);
        check_slots(17);
        check_slots(24);
        check_slots(32);
        $finish;
    end
endmodule
