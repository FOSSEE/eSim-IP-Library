`timescale 1ns/1ps

module tb_dmx512_rx;

    parameter integer CLK_HZ=50_000_000;
    parameter integer BAUD_RATE=250_000;
    parameter integer NUM_CHANNELS=8;
    parameter integer RX_MIN_BREAK_US=88;
    parameter integer RX_MIN_MAB_US=8;

    localparam CLK_PERIOD_NS=20;
    localparam BIT_PERIOD_NS=4000;

    reg clk;
    reg reset;
    reg rx_serial;
    wire [7:0] rx_data;
    wire [7:0] rx_channel_index;
    wire rx_data_valid;
    wire rx_frame_valid;
    wire rx_break_detected;
    wire rx_error;

    integer error_count=0;
    integer tests_passed=0;

    reg [7:0] captured_data [1:NUM_CHANNELS];
    reg [15:0] captured_index[1:NUM_CHANNELS];
    integer channels_received=0;
    integer frames_received=0;

    dmx512_rx #(
        .CLK_HZ(CLK_HZ),
        .BAUD_RATE(BAUD_RATE),
        .NUM_CHANNELS(NUM_CHANNELS),
        .RX_MIN_BREAK_US(RX_MIN_BREAK_US),
        .RX_MIN_MAB_US(RX_MIN_MAB_US)
    ) dut (
        .clk(clk),
        .reset(reset),
        .rx_serial(rx_serial),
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

    task send_serial_byte;
        input [7:0] byte_val;
        input stop1_val;
        input stop2_val;
        integer i;
        begin

            rx_serial=1'b0;
            #BIT_PERIOD_NS;

            for (i=0;i<8;i=i+1) begin
                rx_serial=byte_val[i];
                #BIT_PERIOD_NS;
            end

            rx_serial=stop1_val;
            #BIT_PERIOD_NS;

            rx_serial=stop2_val;
            #BIT_PERIOD_NS;
        end
    endtask

    task send_packet;
        input integer break_us;
        input integer mab_us;
        input [7:0] start_code;
        input [NUM_CHANNELS*8-1:0] slot_values;
        input integer corrupt_stop_slot;
        integer s;
        reg [7:0] cur_byte;
        reg s1, s2;
        begin

            rx_serial=1'b0;
            #(break_us*1000);

            rx_serial=1'b1;
            #(mab_us*1000);

            send_serial_byte(start_code, 1'b1, 1'b1);

            for (s=1;s<=NUM_CHANNELS;s=s+1) begin
                cur_byte=slot_values[(s-1)*8 +: 8];
                if (s==corrupt_stop_slot) begin
                    s1=1'b0;
                    s2=1'b1;
                end else begin
                    s1=1'b1;
                    s2=1'b1;
                end
                send_serial_byte(cur_byte, s1, s2);
            end

            rx_serial=1'b1;
            #(BIT_PERIOD_NS*2);
        end
    endtask

    initial begin
        $display("===============================================================");
        $display("     DMX512 Receiver (dmx512_rx) Testbench Simulation Start    ");
        $display("===============================================================");

        reset=1'b1;
        rx_serial=1'b1;

        #(CLK_PERIOD_NS*5);
        @(negedge clk);
        reset=1'b0;
        #(CLK_PERIOD_NS*10);

        $display("\n--- Test 1: Standard Valid Packet (8 Channels) ---");
        channels_received=0;
        frames_received=0;

        fork
            begin
                send_packet(100, 12, 8'h00,
                            {8'hC3, 8'h7E, 8'h80, 8'h01, 8'hAA, 8'h55, 8'hFF, 8'h00},
                            0);
            end
            begin

                @(posedge rx_break_detected);
                $display("  [PASS] rx_break_detected asserted during BREAK");
                tests_passed=tests_passed+1;
            end
        join

        #(CLK_PERIOD_NS*20);
        if (channels_received!==NUM_CHANNELS) begin
            $display("[ERROR] Expected %0d channels, got %0d", NUM_CHANNELS, channels_received);
            error_count=error_count+1;
        end else begin
            $display("  [PASS] Exactly %0d channel slots received", NUM_CHANNELS);
            tests_passed=tests_passed+1;
        end

        begin : check_test1_values
            reg [NUM_CHANNELS*8-1:0] exp_vals;
            integer c;
            reg [7:0] exp_ch;
            exp_vals={8'hC3, 8'h7E, 8'h80, 8'h01, 8'hAA, 8'h55, 8'hFF, 8'h00};
            for (c=1;c<=NUM_CHANNELS;c=c+1) begin
                exp_ch=exp_vals[(c-1)*8 +: 8];
                if (captured_index[c]!==c) begin
                    $display("[ERROR] Channel index mismatch: expected %0d, got %0d", c, captured_index[c]);
                    error_count=error_count+1;
                end else if (captured_data[c]!==exp_ch) begin
                    $display("[ERROR] Channel %0d data mismatch: expected 8'h%02X, got 8'h%02X",
                             c, exp_ch, captured_data[c]);
                    error_count=error_count+1;
                end else begin
                    $display("  [PASS] Channel %0d confirmed: Data = 8'h%02X", c, captured_data[c]);
                    tests_passed=tests_passed+1;
                end
            end
        end

        if (frames_received!==1) begin
            $display("[ERROR] Expected 1 rx_frame_valid strobe, got %0d", frames_received);
            error_count=error_count+1;
        end else begin
            $display("  [PASS] rx_frame_valid asserted upon packet completion");
            tests_passed=tests_passed+1;
        end

        if (rx_error!==1'b0) begin
            $display("[ERROR] Unexpected rx_error asserted during valid packet");
            error_count=error_count+1;
        end else begin
            $display("  [PASS] rx_error cleanly remained low");
            tests_passed=tests_passed+1;
        end

        #(CLK_PERIOD_NS*50);

        $display("\n--- Test 2: Nonzero Start Code (8'h55) Rejection ---");
        channels_received=0;
        frames_received=0;

        send_packet(100, 12, 8'h55,
                    {8'hFF, 8'hEE, 8'hDD, 8'hCC, 8'hBB, 8'hAA, 8'h99, 8'h88},
                    0);

        #(CLK_PERIOD_NS*20);
        if (rx_error!==1'b1) begin
            $display("[ERROR] rx_error was NOT asserted for nonzero start code");
            error_count=error_count+1;
        end else begin
            $display("  [PASS] rx_error asserted for nonzero start code 8'h55");
            tests_passed=tests_passed+1;
        end

        if (channels_received!==0) begin
            $display("[ERROR] Channel data was erroneously reported despite nonzero start code");
            error_count=error_count+1;
        end else begin
            $display("  [PASS] No channel data reported for rejected start code");
            tests_passed=tests_passed+1;
        end

        #(CLK_PERIOD_NS*50);

        $display("\n--- Test 3: Undersized BREAK (50 us < 88 us) Rejection ---");
        channels_received=0;
        frames_received=0;

        rx_serial=1'b0;
        #(50*1000);
        rx_serial=1'b1;
        #(12*1000);

        send_serial_byte(8'h00, 1'b1, 1'b1);
        send_serial_byte(8'hA5, 1'b1, 1'b1);

        #(CLK_PERIOD_NS*20);
        if (rx_break_detected!==1'b0) begin
            $display("[ERROR] rx_break_detected asserted on undersized BREAK");
            error_count=error_count+1;
        end else begin
            $display("  [PASS] Undersized BREAK correctly ignored");
            tests_passed=tests_passed+1;
        end

        if (channels_received!==0) begin
            $display("[ERROR] Data accepted following invalid BREAK");
            error_count=error_count+1;
        end else begin
            $display("  [PASS] No data accepted after invalid BREAK");
            tests_passed=tests_passed+1;
        end

        #(CLK_PERIOD_NS*50);

        $display("\n--- Test 4: Stop-Bit Framing Error on Channel 2 ---");
        channels_received=0;
        frames_received=0;

        send_packet(100, 12, 8'h00,
                    {8'h88, 8'h77, 8'h66, 8'h55, 8'h44, 8'h33, 8'h22, 8'h11},
                    2);

        #(CLK_PERIOD_NS*20);
        if (rx_error!==1'b1) begin
            $display("[ERROR] rx_error was NOT asserted on Stop Bit corruption");
            error_count=error_count+1;
        end else begin
            $display("  [PASS] Framing error correctly detected and reported via rx_error");
            tests_passed=tests_passed+1;
        end

        #(CLK_PERIOD_NS*50);

        $display("\n--- Test 5: Clean Recovery on Subsequent Valid Packet ---");
        channels_received=0;
        frames_received=0;

        send_packet(100, 12, 8'h00,
                    {8'h18, 8'h07, 8'hF6, 8'hE5, 8'hD4, 8'hC3, 8'hB2, 8'hA1},
                    0);

        #(CLK_PERIOD_NS*20);
        if (rx_error!==1'b0) begin
            $display("[ERROR] rx_error was not cleared upon arrival of next BREAK");
            error_count=error_count+1;
        end else begin
            $display("  [PASS] rx_error cleanly cleared on subsequent BREAK");
            tests_passed=tests_passed+1;
        end

        if (channels_received!==NUM_CHANNELS) begin
            $display("[ERROR] Recovery packet failed: expected %0d channels, got %0d",
                     NUM_CHANNELS, channels_received);
            error_count=error_count+1;
        end else begin
            $display("  [PASS] All %0d channels received during recovery packet", NUM_CHANNELS);
            tests_passed=tests_passed+1;
        end

        if (captured_data[1]!==8'hA1||captured_data[8]!==8'h18) begin
            $display("[ERROR] Recovery data corrupted: Ch1=8'h%02X, Ch8=8'h%02X",
                     captured_data[1], captured_data[8]);
            error_count=error_count+1;
        end else begin
            $display("  [PASS] Recovery packet payload verified accurately");
            tests_passed=tests_passed+1;
        end

        #(CLK_PERIOD_NS*50);

        $display("\n--- Test 6: Consecutive Multi-Packet Streaming ---");
        channels_received=0;
        frames_received=0;

        send_packet(100, 12, 8'h00,
                    {8'hE7, 8'hF8, 8'h09, 8'h1A, 8'h2B, 8'h3C, 8'h4D, 8'h5E},
                    0);

        #(CLK_PERIOD_NS*20);
        if (channels_received!==NUM_CHANNELS||frames_received!==1) begin
            $display("[ERROR] Consecutive streaming failed: ch=%0d, frames=%0d",
                     channels_received, frames_received);
            error_count=error_count+1;
        end else begin
            $display("  [PASS] Consecutive multi-packet streaming successfully verified");
            tests_passed=tests_passed+1;
        end

        #(CLK_PERIOD_NS*50);

        $display("\n===============================================================");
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
