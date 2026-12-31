`timescale 1ns/1ps

module tb_dmx512_tx;

    parameter integer CLK_HZ=50_000_000;
    parameter integer BAUD_RATE=250_000;
    parameter integer BREAK_US=100;
    parameter integer MAB_US=12;
    parameter integer NUM_CHANNELS=8;

    localparam CLK_PERIOD_NS=20;
    localparam BIT_PERIOD_NS=4000;

    reg clk;
    reg reset;
    reg tx_start;
    reg wr_en;
    reg [2:0] data_addr;
    reg [7:0] data_in;
    wire tx_serial;
    wire tx_busy;
    wire tx_done;

    integer error_count=0;
    integer tests_passed=0;

    dmx512_tx #(
        .CLK_HZ(CLK_HZ),
        .BAUD_RATE(BAUD_RATE),
        .BREAK_US(BREAK_US),
        .MAB_US(MAB_US),
        .NUM_CHANNELS(NUM_CHANNELS)
    ) dut (
        .clk(clk),
        .reset(reset),
        .tx_start(tx_start),
        .wr_en(wr_en),
        .data_addr(data_addr),
        .data_in(data_in),
        .tx_serial(tx_serial),
        .tx_busy(tx_busy),
        .tx_done(tx_done)
    );

    initial clk=1'b0;
    always #(CLK_PERIOD_NS/2) clk=~clk;

    task sample_uart_bits;
        output [7:0] rx_byte;
        output framing_ok;
        integer b;
        reg [7:0] data_accum;
        begin
            framing_ok=1'b1;

            #(BIT_PERIOD_NS/2);
            if (tx_serial!==1'b0) begin
                $display("[ERROR @ %0t ns] Start bit center is not 0 (got %b)", $time, tx_serial);
                framing_ok=1'b0;
            end

            for (b=0;b<8;b=b+1) begin
                #BIT_PERIOD_NS;
                data_accum[b]=tx_serial;
            end
            rx_byte=data_accum;

            #BIT_PERIOD_NS;
            if (tx_serial!==1'b1) begin
                $display("[ERROR @ %0t ns] Stop bit 1 is not 1 (got %b)", $time, tx_serial);
                framing_ok=1'b0;
            end

            #BIT_PERIOD_NS;
            if (tx_serial!==1'b1) begin
                $display("[ERROR @ %0t ns] Stop bit 2 is not 1 (got %b)", $time, tx_serial);
                framing_ok=1'b0;
            end

            #(BIT_PERIOD_NS/4);
        end
    endtask

    task send_and_verify_packet;
        input [NUM_CHANNELS*8-1:0] expected_channels;
        input [8*60-1:0] packet_label;
        time t_break_start, t_break_end, t_mab_end;
        real break_duration_us, mab_duration_us;
        reg [7:0] received_byte;
        reg frame_ok;
        integer ch;
        reg [7:0] exp_byte;
        begin
            $display("--- Starting verification of %0s ---", packet_label);

            for (ch=0; ch<NUM_CHANNELS; ch=ch+1) begin
                @(posedge clk);
                wr_en=1'b1;
                data_addr=ch[2:0];
                data_in=expected_channels[ch*8 +: 8];
            end
            @(posedge clk);
            wr_en=1'b0;

            @(posedge clk);
            tx_start=1'b1;
            @(posedge clk);
            tx_start=1'b0;
            t_break_start=$time;

            if (tx_busy!==1'b1) begin
                $display("[ERROR @ %0t ns] tx_busy not asserted at BREAK start", $time);
                error_count=error_count+1;
            end

            @(posedge tx_serial);
            t_break_end=$time;
            break_duration_us=(t_break_end-t_break_start)/1000.0;
            $display("  [INFO] Measured BREAK duration = %0.2f us (Expected: %0d us)",
                     break_duration_us, BREAK_US);
            if (break_duration_us<(BREAK_US-0.05)||break_duration_us>(BREAK_US+0.05)) begin
                $display("[ERROR] BREAK duration out of tolerance (+/- 1 cycle)");
                error_count=error_count+1;
            end else begin
                tests_passed=tests_passed+1;
            end

            @(negedge tx_serial);
            t_mab_end=$time;
            mab_duration_us=(t_mab_end-t_break_end)/1000.0;
            $display("  [INFO] Measured MAB duration = %0.2f us (Expected: %0d us)",
                     mab_duration_us, MAB_US);
            if (mab_duration_us<(MAB_US-0.05)||mab_duration_us>(MAB_US+0.05)) begin
                $display("[ERROR] MAB duration out of tolerance (+/- 1 cycle)");
                error_count=error_count+1;
            end else begin
                tests_passed=tests_passed+1;
            end

            sample_uart_bits(received_byte, frame_ok);
            if (!frame_ok) begin
                $display("[ERROR] Start Code framing error detected");
                error_count=error_count+1;
            end else if (received_byte!==8'h00) begin
                $display("[ERROR] Start Code mismatch! Expected 8'h00, Got 8'h%02X", received_byte);
                error_count=error_count+1;
            end else begin
                $display("  [PASS] Start Code received correctly: 8'h%02X", received_byte);
                tests_passed=tests_passed+1;
            end

            for (ch=1;ch<=NUM_CHANNELS;ch=ch+1) begin
                @(negedge tx_serial);
                sample_uart_bits(received_byte, frame_ok);
                exp_byte=expected_channels[(ch-1)*8 +: 8];
                if (!frame_ok) begin
                    $display("[ERROR] Framing error on Channel %0d", ch);
                    error_count=error_count+1;
                end else if (received_byte!==exp_byte) begin
                    $display("[ERROR] Channel %0d mismatch! Expected 8'h%02X, Got 8'h%02X",
                             ch, exp_byte, received_byte);
                    error_count=error_count+1;
                end else begin
                    $display("  [PASS] Channel %0d correctly verified: 8'h%02X", ch, received_byte);
                    tests_passed=tests_passed+1;
                end
            end

            @(posedge tx_done);
            $display("  [PASS] tx_done pulse asserted on packet completion");
            tests_passed=tests_passed+1;

            @(posedge clk);
            #1;
            if (tx_done!==1'b0) begin
                $display("[ERROR @ %0t ns] tx_done is not a single-cycle pulse", $time);
                error_count=error_count+1;
            end else begin
                $display("  [PASS] tx_done single-cycle deassertion verified");
                tests_passed=tests_passed+1;
            end

            if (tx_busy!==1'b0) begin
                $display("[ERROR @ %0t ns] tx_busy not deasserted after packet completion", $time);
                error_count=error_count+1;
            end else begin
                $display("  [PASS] tx_busy correctly idle");
                tests_passed=tests_passed+1;
            end

            if (tx_serial!==1'b1) begin
                $display("[ERROR @ %0t ns] tx_serial did not return to idle high", $time);
                error_count=error_count+1;
            end else begin
                $display("  [PASS] tx_serial idle state verified (high)");
                tests_passed=tests_passed+1;
            end
        end
    endtask

    initial begin
        $display("===============================================================");
        $display("   DMX512 Transmitter (dmx512_tx) Testbench Simulation Start   ");
        $display("===============================================================");

        reset=1'b1;
        tx_start=1'b0;
        wr_en=1'b0;
        data_addr=3'd0;
        data_in=8'h00;

        #(CLK_PERIOD_NS*5);
        @(negedge clk);
        reset=1'b0;
        $display("[INFO @ %0t ns] Reset released. Checking initial idle states...", $time);

        if (tx_serial!==1'b1||tx_busy!==1'b0||tx_done!==1'b0) begin
            $display("[ERROR] Initial idle state check failed: tx_serial=%b, tx_busy=%b, tx_done=%b",
                     tx_serial, tx_busy, tx_done);
            error_count=error_count+1;
        end else begin
            $display("  [PASS] Idle states verified: tx_serial=1, tx_busy=0, tx_done=0");
            tests_passed=tests_passed+1;
        end

        #(CLK_PERIOD_NS*10);

        send_and_verify_packet(
            {8'hC3, 8'h7E, 8'h80, 8'h01, 8'hAA, 8'h55, 8'hFF, 8'h00},
            "Packet 1 (Standard Recognizable Test Values)"
        );

        #(CLK_PERIOD_NS*50);

        send_and_verify_packet(
            {8'h88, 8'h77, 8'h66, 8'h55, 8'h44, 8'h33, 8'h22, 8'h11},
            "Packet 2 (Consecutive Alternate Packet)"
        );

        #(CLK_PERIOD_NS*50);

        $display("===============================================================");
        $display("                   SIMULATION RESULT SUMMARY                   ");
        $display("===============================================================");
        $display(" Tests Passed : %0d", tests_passed);
        $display(" Errors Found : %0d", error_count);
        if (error_count==0) begin
            $display(" STATUS: >>> ALL TESTS PASSED <<<");
        end else begin
            $display(" STATUS: >>> FAILURES ENCOUNTERED <<<");
        end
        $display("===============================================================");

        $finish;
    end

endmodule
