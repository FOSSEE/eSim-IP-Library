
`timescale 1ns/1ps

module tb_tree_plru_4way;

    reg clk;
    reg rst;
    reg access_valid;
    reg [1:0] access_way;
    reg replace_valid;

    wire [1:0] victim_way;
    wire victim_valid;
    wire [2:0] tree_state;

    integer errors;

    tree_plru_4way DUT (
        .clk(clk),
        .rst(rst),
        .access_valid(access_valid),
        .access_way(access_way),
        .replace_valid(replace_valid),
        .victim_way(victim_way),
        .victim_valid(victim_valid),
        .tree_state(tree_state)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    task check_victim;
        input [1:0] expected;
        begin
            #1;
            if (victim_way !== expected) begin
                $display("FAIL: Expected victim=%d, Got=%d",
                         expected, victim_way);
                errors = errors + 1;
            end
            else begin
                $display("PASS: Victim=%d, State=%b",
                         victim_way, tree_state);
            end
        end
    endtask

    initial begin
        errors = 0;

        rst = 1;
        access_valid = 0;
        access_way = 0;
        replace_valid = 0;

        #12;
        rst = 0;

        // Initial state: 000
        check_victim(2'd0);

        // Access Way 0
        @(negedge clk);
        access_valid = 1;
        access_way = 2'd0;

        @(posedge clk);
        #1;
        access_valid = 0;
        check_victim(2'd2);

        // Access Way 2
        @(negedge clk);
        access_valid = 1;
        access_way = 2'd2;

        @(posedge clk);
        #1;
        access_valid = 0;
        check_victim(2'd1);

        // Access Way 1
        @(negedge clk);
        access_valid = 1;
        access_way = 2'd1;

        @(posedge clk);
        #1;
        access_valid = 0;
        check_victim(2'd3);

        // Access Way 3
        @(negedge clk);
        access_valid = 1;
        access_way = 2'd3;

        @(posedge clk);
        #1;
        access_valid = 0;
        check_victim(2'd0);

        // Test replacement valid
        replace_valid = 1;
        #1;

        if (victim_valid !== 1'b1) begin
            $display("FAIL: victim_valid not asserted");
            errors = errors + 1;
        end
        else
            $display("PASS: Replacement valid asserted");

        replace_valid = 0;
        #10;

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("TESTS FAILED: %d errors", errors);

        $finish;
    end

endmodule
