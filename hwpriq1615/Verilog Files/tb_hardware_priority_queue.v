
`timescale 1ns/1ps

module tb_hardware_priority_queue;

    reg clk;
    reg rst;
    reg enqueue;
    reg dequeue;
    reg [7:0] data_in;
    reg [3:0] priority_in;

    wire [7:0] data_out;
    wire [3:0] priority_out;
    wire full;
    wire empty;
    wire valid;

    integer checks;
    integer errors;
    integer i;
    integer j;
    integer best_idx;

    // DUT
    hardware_priority_queue DUT (
        .clk(clk),
        .rst(rst),
        .enqueue(enqueue),
        .dequeue(dequeue),
        .data_in(data_in),
        .priority_in(priority_in),
        .data_out(data_out),
        .priority_out(priority_out),
        .full(full),
        .empty(empty),
        .valid(valid)
    );

    // Independent reference model.
    // Entries are stored in insertion order.
    reg [7:0] model_data [0:7];
    reg [3:0] model_priority [0:7];
    integer model_count;

    // Clock: 10 ns period
    always #5 clk = ~clk;

    // Compare DUT outputs with reference model
    task check_outputs;
        integer k;
        integer winner;
        begin
            checks = checks + 1;
            winner = -1;

            if (model_count > 0) begin
                winner = 0;

                // Higher priority wins.
                // Equal priority: earlier entry wins.
                for (k = 1; k < model_count; k = k + 1) begin
                    if (model_priority[k] >
                        model_priority[winner])
                        winner = k;
                end
            end

            if (model_count == 0) begin
                if (data_out !== 8'b0 ||
                    priority_out !== 4'b0 ||
                    empty !== 1'b1 ||
                    full !== 1'b0 ||
                    valid !== 1'b0) begin

                    errors = errors + 1;
                    $display("ERROR: Expected EMPTY queue");
                    $display("Time=%0t data=%h priority=%h",
                             $time, data_out, priority_out);
                end
            end
            else begin
                if (data_out !== model_data[winner] ||
                    priority_out !== model_priority[winner] ||
                    empty !== 1'b0 ||
                    full !== (model_count == 8) ||
                    valid !== 1'b1) begin

                    errors = errors + 1;
                    $display("ERROR: Output mismatch");
                    $display("Time=%0t", $time);
                    $display("Expected data=%h priority=%h",
                             model_data[winner],
                             model_priority[winner]);
                    $display("Actual   data=%h priority=%h",
                             data_out, priority_out);
                end
            end
        end
    endtask

    // Apply one enqueue/dequeue operation
    task apply_cycle;
        input en;
        input deq;
        input [7:0] din;
        input [3:0] pri;

        integer k;
        integer winner;
        begin
            @(negedge clk);

            enqueue = en;
            dequeue = deq;
            data_in = din;
            priority_in = pri;

            // Check current outputs before active clock edge
            #1;
            check_outputs;

            @(posedge clk);

            // First remove highest-priority entry
            if (deq && model_count > 0) begin
                winner = 0;

                for (k = 1; k < model_count; k = k + 1) begin
                    if (model_priority[k] >
                        model_priority[winner])
                        winner = k;
                end

                // Remove winner while preserving insertion order
                for (k = winner; k < model_count - 1; k = k + 1) begin
                    model_data[k] = model_data[k+1];
                    model_priority[k] = model_priority[k+1];
                end

                model_count = model_count - 1;
            end

            // Then insert new entry if space is available
            if (en && model_count < 8) begin
                model_data[model_count] = din;
                model_priority[model_count] = pri;
                model_count = model_count + 1;
            end

            #1;
            check_outputs;
        end
    endtask

    // Reset queue
    task reset_queue;
        begin
            @(negedge clk);
            rst = 1'b1;
            enqueue = 1'b0;
            dequeue = 1'b0;

            @(posedge clk);
            model_count = 0;

            for (i = 0; i < 8; i = i + 1) begin
                model_data[i] = 0;
                model_priority[i] = 0;
            end

            #1;
            check_outputs;

            @(negedge clk);
            rst = 1'b0;
        end
    endtask

    // Test sequence
    initial begin

        clk = 0;
        rst = 1;
        enqueue = 0;
        dequeue = 0;
        data_in = 0;
        priority_in = 0;

        checks = 0;
        errors = 0;
        model_count = 0;

        #12;
        check_outputs;
        rst = 0;

        $display("\n==================================");
        $display(" HARDWARE PRIORITY QUEUE TEST");
        $display("==================================");

        // TEST 1: Empty queue
        $display("\nTEST 1: Empty queue");
        apply_cycle(0, 1, 8'h00, 4'd0);

        // TEST 2: Single entry
        $display("\nTEST 2: Single entry");
        apply_cycle(1, 0, 8'hA1, 4'd5);
        apply_cycle(0, 1, 8'h00, 4'd0);

        // TEST 3: Priority boundary values
        $display("\nTEST 3: Priority 0 and 15");
        apply_cycle(1, 0, 8'h10, 4'd0);
        apply_cycle(1, 0, 8'hF0, 4'd15);
        apply_cycle(0, 1, 0, 0);
        apply_cycle(0, 1, 0, 0);

        // TEST 4: Data boundary values
        $display("\nTEST 4: Data 00 and FF");
        apply_cycle(1, 0, 8'h00, 4'd3);
        apply_cycle(1, 0, 8'hFF, 4'd9);
        apply_cycle(0, 1, 0, 0);
        apply_cycle(0, 1, 0, 0);

        // TEST 5: Mixed priorities
        $display("\nTEST 5: Mixed priorities");
        apply_cycle(1, 0, 8'h11, 4'd2);
        apply_cycle(1, 0, 8'h22, 4'd12);
        apply_cycle(1, 0, 8'h33, 4'd7);
        apply_cycle(1, 0, 8'h44, 4'd15);

        apply_cycle(0, 1, 0, 0);
        apply_cycle(0, 1, 0, 0);
        apply_cycle(0, 1, 0, 0);
        apply_cycle(0, 1, 0, 0);

        // TEST 6: Equal priority FIFO tie-breaking
        $display("\nTEST 6: Equal priority FIFO");

        apply_cycle(1, 0, 8'hA1, 4'd8);
        apply_cycle(1, 0, 8'hA2, 4'd8);
        apply_cycle(1, 0, 8'hA3, 4'd8);
        apply_cycle(1, 0, 8'hA4, 4'd8);

        apply_cycle(0, 1, 0, 0);
        apply_cycle(0, 1, 0, 0);
        apply_cycle(0, 1, 0, 0);
        apply_cycle(0, 1, 0, 0);

        // TEST 7: Fill all eight entries
        $display("\nTEST 7: Full queue");

        apply_cycle(1, 0, 8'h01, 4'd1);
        apply_cycle(1, 0, 8'h02, 4'd2);
        apply_cycle(1, 0, 8'h03, 4'd3);
        apply_cycle(1, 0, 8'h04, 4'd4);
        apply_cycle(1, 0, 8'h05, 4'd5);
        apply_cycle(1, 0, 8'h06, 4'd6);
        apply_cycle(1, 0, 8'h07, 4'd7);
        apply_cycle(1, 0, 8'h08, 4'd8);

        // TEST 8: Ninth entry should be rejected
        $display("\nTEST 8: Overflow rejection");
        apply_cycle(1, 0, 8'h99, 4'd15);

        // TEST 9: Simultaneous enqueue and dequeue when full
        $display("\nTEST 9: Simultaneous operation when full");
        apply_cycle(1, 1, 8'hAA, 4'd14);

        // TEST 10: Drain queue
        $display("\nTEST 10: Drain queue");
        for (i = 0; i < 8; i = i + 1)
            apply_cycle(0, 1, 0, 0);

        // TEST 11: Simultaneous operation when empty
        $display("\nTEST 11: Simultaneous operation when empty");
        apply_cycle(1, 1, 8'hB1, 4'd6);

        // TEST 12: One-entry replacement
        $display("\nTEST 12: One-entry replacement");
        apply_cycle(1, 0, 8'hB2, 4'd10);
        apply_cycle(1, 1, 8'hB3, 4'd12);
        apply_cycle(0, 1, 0, 0);

        // TEST 13: Storage slot reuse
        $display("\nTEST 13: Storage slot reuse");
        apply_cycle(1, 0, 8'hC1, 4'd4);
        apply_cycle(1, 0, 8'hC2, 4'd9);
        apply_cycle(0, 1, 0, 0);
        apply_cycle(1, 0, 8'hC3, 4'd11);
        apply_cycle(0, 1, 0, 0);
        apply_cycle(0, 1, 0, 0);

        // TEST 14: Reset while partially full
        $display("\nTEST 14: Reset while partially full");
        apply_cycle(1, 0, 8'hD1, 4'd4);
        apply_cycle(1, 0, 8'hD2, 4'd8);
        reset_queue;

        // TEST 15: Reset while full
        $display("\nTEST 15: Reset while full");
        for (i = 0; i < 8; i = i + 1)
            apply_cycle(1, 0, i, i);

        reset_queue;

        // TEST 16: Repeated enqueue/dequeue
        $display("\nTEST 16: Repeated operations");
        for (i = 0; i < 20; i = i + 1) begin
            apply_cycle(1, 0, i, i % 16);
            if ((i % 2) == 0)
                apply_cycle(0, 1, 0, 0);
        end

        // TEST 17: Randomized testing
        $display("\nTEST 17: Randomized testing");

        for (i = 0; i < 500; i = i + 1) begin
            apply_cycle(
                $random,
                $random,
                $random,
                $random
            );
        end

        // Empty the queue at the end
        for (i = 0; i < 8; i = i + 1)
            apply_cycle(0, 1, 0, 0);

        $display("\n==================================");
        $display(" TEST SUMMARY");
        $display("==================================");
        $display("Total checks = %0d", checks);
        $display("Total errors = %0d", errors);

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("TEST FAILED");

        $finish;
    end

endmodule
