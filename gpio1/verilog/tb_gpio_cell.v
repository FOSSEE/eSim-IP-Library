`timescale 1ns/1ps
module tb_gpio_cell;
    reg  clk, reset, direction, data_in, gpio_in;
    wire gpio_out, gpio_oe, data_out;
    integer errors;

    gpio_cell dut (.clk(clk), .reset(reset), .direction(direction),
                   .data_in(data_in), .gpio_in(gpio_in),
                   .gpio_out(gpio_out), .gpio_oe(gpio_oe), .data_out(data_out));

    initial clk = 0;
    always #5 clk = ~clk;

    task check;
        input got;
        input expected;
        input [7:0] tc;
        begin
            if (got !== expected) begin
                errors = errors + 1;
                $display("FAIL TC%0d : got=%b expected=%b time=%0t", tc, got, expected, $time);
            end else
                $display("PASS TC%0d : value=%b", tc, got);
        end
    endtask

    initial begin
        $dumpfile("gpio_cell_tb.vcd");
        $dumpvars(0, tb_gpio_cell);
        errors = 0; reset = 1; direction = 0; data_in = 0; gpio_in = 0;

        // TC1 reset
        repeat (3) @(posedge clk); #1
        check(gpio_out, 1'b0, 1);
        check(gpio_oe, 1'b0, 1);
        reset = 0;

        // TC2 output mode: write 1 then 0
        direction = 1; data_in = 1; repeat (2) @(posedge clk); #1
        check(gpio_out, 1'b1, 2);
        check(gpio_oe, 1'b1, 2);
        data_in = 0; repeat (2) @(posedge clk); #1
        check(gpio_out, 1'b0, 2);

        // TC3 input mode: apply 1 then 0 (2-clock latency)
        direction = 0; data_in = 1;
        gpio_in = 1; repeat (4) @(posedge clk); #1
        check(data_out, 1'b1, 3);
        check(gpio_out, 1'b0, 3);
        gpio_in = 0; repeat (4) @(posedge clk); #1
        check(data_out, 1'b0, 3);

        // TC4 direction change input -> output -> input
        gpio_in = 1; repeat (4) @(posedge clk); #1
        check(data_out, 1'b1, 4);
        direction = 1; data_in = 1; repeat (2) @(posedge clk); #1
        check(gpio_out, 1'b1, 4);
        check(data_out, 1'b0, 4);
        direction = 0; repeat (4) @(posedge clk); #1
        check(gpio_out, 1'b0, 4);
        check(data_out, 1'b1, 4);

        // TC5 reset during operation
        direction = 1; data_in = 1; repeat (2) @(posedge clk);
        reset = 1; repeat (2) @(posedge clk); #1
        check(gpio_out, 1'b0, 5);
        reset = 0;

        $display("=== DONE : %0d errors ===", errors);
        $finish;
    end
endmodule
