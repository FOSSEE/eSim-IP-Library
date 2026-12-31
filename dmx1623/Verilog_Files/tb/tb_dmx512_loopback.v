`timescale 1ns/1ps

module tb_dmx512_loopback;

    parameter integer CLK_HZ=50_000_000;
    parameter integer BAUD_RATE=250_000;
    parameter integer NUM_CHANNELS=8;
    parameter integer TX_BREAK_US=100;
    parameter integer TX_MAB_US=12;
    parameter integer RX_MIN_BREAK_US=88;
    parameter integer RX_MIN_MAB_US=8;

    localparam CLK_PERIOD_NS=20;

    reg clk;
    reg reset;
    reg tx_start;
    reg tx_wr_en;
    reg [2:0] tx_data_addr;
    reg [7:0] tx_data_in;
    wire tx_serial;
    wire tx_busy;
    wire tx_done;

    wire serial_loop;
    wire [7:0] rx_data;
    wire [7:0] rx_channel_index;
    wire rx_data_valid;
    wire rx_frame_valid;
    wire rx_break_detected;
    wire rx_error;

    assign serial_loop=tx_serial;

    integer error_count=0;
    integer tests_passed=0;

    reg [7:0] captured_data [1:NUM_CHANNELS];
    reg [7:0] captured_index[1:NUM_CHANNELS];
    integer channels_received=0;
    integer frames_received=0;
    reg break_seen=1'b0;

    DMX512_Transmitter_Receiver_IP #(
        .CLK_HZ(CLK_HZ),
        .BAUD_RATE(BAUD_RATE),
        .NUM_CHANNELS(NUM_CHANNELS),
        .TX_BREAK_US(TX_BREAK_US),
        .TX_MAB_US(TX_MAB_US),
        .RX_MIN_BREAK_US(RX_MIN_BREAK_US),
        .RX_MIN_MAB_US(RX_MIN_MAB_US)
    ) dut (
        .clk(clk),
        .reset(reset),
        .tx_start(tx_start),
        .tx_wr_en(tx_wr_en),
        .tx_data_addr(tx_data_addr),
        .tx_data_in(tx_data_in),
        .tx_serial(tx_serial),
        .tx_busy(tx_busy),
        .tx_done(tx_done),
        .rx_serial(serial_loop),
        .rx_data(rx_data),
        .rx_channel_index(rx_channel_index),
        .rx_data_valid(rx_data_valid),
        .rx_frame_valid(rx_frame_valid),
        .rx_break_detected(rx_break_detected),
        .rx_error(rx_error)
    );

    initial clk=1'b0;
    always #(CLK_PERIOD_NS/2) clk=~clk;

    always @(posedge clk) begin
        if (rx_break_detected) begin
            break_seen=1'b1;
        end
        if (rx_data_valid) begin
            channels_received=channels_received+1;
            if (rx_channel_index>=1&&rx_channel_index<=NUM_CHANNELS) begin
                captured_data[rx_channel_index]=rx_data;
                captured_index[rx_channel_index]=rx_channel_index;
            end
        end
        if (rx_frame_valid) begin
            frames_received=frames_received+1;
        end
    end

    task run_loopback_test;
        input [NUM_CHANNELS*8-1:0] test_payload;
        input [8*60-1:0] test_label;
        integer ch;
        reg [7:0] expected_byte;
        begin
            $display("\n--- Starting: %0s ---", test_label);

            channels_received=0;
            frames_received=0;
            break_seen=1'b0;

            for (ch=0; ch<NUM_CHANNELS; ch=ch+1) begin
                @(posedge clk);
                tx_wr_en=1'b1;
                tx_data_addr=ch[2:0];
                tx_data_in=test_payload[ch*8 +: 8];
            end
            @(posedge clk);
            tx_wr_en=1'b0;

            @(posedge clk);
            tx_start=1'b1;
            @(posedge clk);
            tx_start=1'b0;

            @(posedge tx_done);
            $display("  [PASS] Transmitter asserted tx_done strobe");
            tests_passed=tests_passed+1;

            @(posedge clk);
            #1;
            if (tx_done!==1'b0) begin
                $display("[ERROR] tx_done is not a single-cycle pulse");
                error_count=error_count+1;
            end else begin
                $display("  [PASS] tx_done single-cycle deassertion verified");
                tests_passed=tests_passed+1;
            end

            if (tx_busy!==1'b0) begin
                $display("[ERROR] tx_busy not idle after packet completion");
                error_count=error_count+1;
            end else begin
                $display("  [PASS] tx_busy deasserted to idle");
                tests_passed=tests_passed+1;
            end

            if (!break_seen) begin
                $display("[ERROR] Receiver did not detect BREAK condition");
                error_count=error_count+1;
            end else begin
                $display("  [PASS] Receiver detected BREAK accurately");
                tests_passed=tests_passed+1;
            end

            if (channels_received!==NUM_CHANNELS) begin
                $display("[ERROR] Expected %0d channel bytes received, got %0d",
                         NUM_CHANNELS, channels_received);
                error_count=error_count+1;
            end else begin
                $display("  [PASS] Exactly %0d channel slots received", NUM_CHANNELS);
                tests_passed=tests_passed+1;
            end

            for (ch=1;ch<=NUM_CHANNELS;ch=ch+1) begin
                expected_byte=test_payload[(ch-1)*8 +: 8];
                if (captured_data[ch]!==expected_byte||captured_index[ch]!==ch) begin
                    $display("[ERROR] Mismatch on Channel %0d: expected Data=8'h%02X, Index=%0d; got Data=8'h%02X, Index=%0d",
                             ch, expected_byte, ch, captured_data[ch], captured_index[ch]);
                    error_count=error_count+1;
                end else begin
                    $display("  [PASS] Channel %0d matched: Index = %0d, Data = 8'h%02X",
                             ch, captured_index[ch], captured_data[ch]);
                    tests_passed=tests_passed+1;
                end
            end

            if (frames_received<1) begin
                $display("[ERROR] rx_frame_valid was not asserted for valid packet");
                error_count=error_count+1;
            end else begin
                $display("  [PASS] rx_frame_valid asserted upon configured packet completion");
                tests_passed=tests_passed+1;
            end

            if (rx_error!==1'b0) begin
                $display("[ERROR] Receiver unexpectedly reported rx_error=1 during valid loopback");
                error_count=error_count+1;
            end else begin
                $display("  [PASS] Zero receiver errors reported (rx_error = 0)");
                tests_passed=tests_passed+1;
            end
        end
    endtask

    initial begin
        $display("===============================================================");
        $display("   DMX512 Top-Level IP Loopback Testbench Simulation Start     ");
        $display("===============================================================");

        reset=1'b1;
        tx_start=1'b0;
        tx_wr_en=1'b0;
        tx_data_addr=3'd0;
        tx_data_in=8'h00;

        #(CLK_PERIOD_NS*5);
        @(negedge clk);
        reset=1'b0;
        $display("[INFO @ %0t ns] Reset released. Beginning loopback tests...", $time);

        #(CLK_PERIOD_NS*10);

        run_loopback_test(
            {8'hC3, 8'h7E, 8'h80, 8'h01, 8'hAA, 8'h55, 8'hFF, 8'h00},
            "Loopback Packet 1 (Standard Recognizable Test Values)"
        );

        #(CLK_PERIOD_NS*50);

        run_loopback_test(
            {8'h3C, 8'h81, 8'h7F, 8'hFE, 8'h55, 8'hAA, 8'h00, 8'hFF},
            "Loopback Packet 2 (Inverted Payload Back-to-Back Test)"
        );

        #(CLK_PERIOD_NS*50);

        $display("===============================================================");
        $display("                   SIMULATION RESULT SUMMARY                   ");
        $display("===============================================================");
        $display(" Tests Passed : %0d", tests_passed);
        $display(" Errors Found : %0d", error_count);
        if (error_count==0) begin
            $display(" STATUS: >>> ALL LOOPBACK TESTS PASSED <<<");
        end else begin
            $display(" STATUS: >>> LOOPBACK FAILURES ENCOUNTERED <<<");
        end
        $display("===============================================================");

        $finish;
    end

endmodule
