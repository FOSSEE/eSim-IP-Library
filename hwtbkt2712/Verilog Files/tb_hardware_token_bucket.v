
`timescale 1ns / 1ps

module hardware_token_bucket_tb;

    reg clk;
    reg rst;

    reg packet_req;
    reg [7:0] packet_cost;

    reg [7:0] bucket_capacity;
    reg [7:0] refill_interval;

    wire packet_accept;
    wire packet_reject;

    wire [7:0] token_count;

    wire bucket_full;
    wire bucket_empty;

    // Instantiate the DUT
    hardware_token_bucket DUT (
        .clk(clk),
        .rst(rst),
        .packet_req(packet_req),
        .packet_cost(packet_cost),
        .bucket_capacity(bucket_capacity),
        .refill_interval(refill_interval),
        .packet_accept(packet_accept),
        .packet_reject(packet_reject),
        .token_count(token_count),
        .bucket_full(bucket_full),
        .bucket_empty(bucket_empty)
    );

    // Clock generation: 10 ns period
    always #5 clk = ~clk;

    initial begin

        // Initialize inputs
        clk = 0;
        rst = 1;

        packet_req = 0;
        packet_cost = 8'd3;

        bucket_capacity = 8'd10;
        refill_interval = 8'd4;

        $monitor(
            "Time=%0t | Request=%b | Cost=%d | Tokens=%d | Accept=%b | Reject=%b | Full=%b | Empty=%b",
            $time,
            packet_req,
            packet_cost,
            token_count,
            packet_accept,
            packet_reject,
            bucket_full,
            bucket_empty
        );

        // Reset
        #12;
        rst = 0;

        // Wait after reset
        #8;

        // Test 1: First packet
        packet_req = 1;
        #10;
        packet_req = 0;

        // Test 2: Second packet
        #10;
        packet_req = 1;
        #10;
        packet_req = 0;

        // Test 3: Third packet
        #10;
        packet_req = 1;
        #10;
        packet_req = 0;

        // Test 4: Insufficient tokens
        #10;
        packet_req = 1;
        #10;
        packet_req = 0;

        // Allow token replenishment
        #50;

        // Test 5: Packet after replenishment
        packet_req = 1;
        #10;
        packet_req = 0;

        // Wait for bucket refill
        #60;

        $finish;

    end

endmodule
