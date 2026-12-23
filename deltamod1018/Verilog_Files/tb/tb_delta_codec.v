`timescale 1ns/1ps

module tb_delta_codec;

    localparam DATA_WIDTH=8;
    localparam STEP_SIZE=4;
    localparam CLK_PERIOD=10;

    localparam signed [DATA_WIDTH-1:0] MAX_VAL={1'b0, {(DATA_WIDTH-1){1'b1}}};
    localparam signed [DATA_WIDTH-1:0] MIN_VAL={1'b1, {(DATA_WIDTH-1){1'b0}}};

    localparam STEP_ALT=8;

    // Primary DUT signals (8-bit, STEP_SIZE=4)
    reg clk;
    reg rst;
    reg signed [DATA_WIDTH-1:0] sample_code;
    wire dm_bit;
    wire dm_valid;
    wire signed [DATA_WIDTH-1:0] tx_level;
    wire signed [DATA_WIDTH-1:0] rx_level;

    // Parameterized STEP_SIZE=8 DUT signals (8-bit, STEP_SIZE=8)
    reg rst_s8;
    reg signed [DATA_WIDTH-1:0] sample_code_s8;
    wire dm_bit_s8;
    wire dm_valid_s8;
    wire signed [DATA_WIDTH-1:0] tx_level_s8;
    wire signed [DATA_WIDTH-1:0] rx_level_s8;

    // Standalone decoder signals for explicit dm_valid=0 hold verification
    reg rst_dec_hold;
    reg dm_bit_hold;
    reg dm_valid_hold;
    wire signed [DATA_WIDTH-1:0] rx_level_hold;

    // Independent golden reference state
    reg exp_dm_bit;
    reg exp_dm_valid;
    reg signed [DATA_WIDTH-1:0] exp_tx_level;
    reg signed [DATA_WIDTH-1:0] exp_rx_level;
    reg signed [DATA_WIDTH-1:0] prev_tx_level;

    integer total_tests;
    integer passed_tests;
    integer failed_tests;
    integer error_count;
    integer cycle_count;
    reg [8*40-1:0] current_test_name;

    // Primary DUT instantiation
    delta_codec_top #(
        .STEP_SIZE(STEP_SIZE)
    ) dut(
        .clk(clk),
        .rst(rst),
        .sample_code(sample_code),
        .dm_bit(dm_bit),
        .dm_valid(dm_valid),
        .tx_level(tx_level),
        .rx_level(rx_level)
    );

    // Parameterized STEP_SIZE=8 instance
    delta_codec_top #(
        .STEP_SIZE(STEP_ALT)
    ) dut_step8(
        .clk(clk),
        .rst(rst_s8),
        .sample_code(sample_code_s8),
        .dm_bit(dm_bit_s8),
        .dm_valid(dm_valid_s8),
        .tx_level(tx_level_s8),
        .rx_level(rx_level_s8)
    );

    // Standalone decoder instance for dm_valid=0 hold verification
    delta_decoder #(
        .STEP_SIZE(STEP_SIZE)
    ) dut_dec_hold(
        .clk(clk),
        .rst(rst_dec_hold),
        .dm_bit(dm_bit_hold),
        .dm_valid(dm_valid_hold),
        .rx_level(rx_level_hold)
    );

    // Clock generation
    initial begin
        clk=1'b0;
        forever #(CLK_PERIOD/2) clk= ~clk;
    end

    // Reference saturating accumulator function
    function signed [DATA_WIDTH-1:0] calc_sat_step;
        input signed [DATA_WIDTH-1:0] level;
        input bit_val;
        reg signed [DATA_WIDTH+1:0] level_ext;
        reg signed [DATA_WIDTH+1:0] step_ext;
        reg signed [DATA_WIDTH+1:0] max_ext;
        reg signed [DATA_WIDTH+1:0] min_ext;
        reg signed [DATA_WIDTH+1:0] unclamped;
        begin
            level_ext={{2{level[DATA_WIDTH-1]}}, level};
            step_ext={2'b00, STEP_SIZE[DATA_WIDTH-1:0]};
            max_ext={3'b000, {(DATA_WIDTH-1){1'b1}}};
            min_ext={3'b111, {(DATA_WIDTH-1){1'b0}}};
            unclamped=bit_val?(level_ext+step_ext): (level_ext-step_ext);
            if (unclamped>max_ext) begin
                calc_sat_step=MAX_VAL;
            end else if (unclamped<min_ext) begin
                calc_sat_step=MIN_VAL;
            end else begin
                calc_sat_step=unclamped[DATA_WIDTH-1:0];
            end
        end
    endfunction

    // Deterministic 64-sample quantized sine lookup table (amplitude = 80)
    function signed [DATA_WIDTH-1:0] sine_lut;
        input [5:0] idx;
        begin
            case (idx)
                6'd0: sine_lut=8'sd0;
                6'd1: sine_lut=8'sd8;
                6'd2: sine_lut=8'sd16;
                6'd3: sine_lut=8'sd23;
                6'd4: sine_lut=8'sd31;
                6'd5: sine_lut=8'sd38;
                6'd6: sine_lut=8'sd44;
                6'd7: sine_lut=8'sd51;
                6'd8: sine_lut=8'sd57;
                6'd9: sine_lut=8'sd62;
                6'd10: sine_lut=8'sd67;
                6'd11: sine_lut=8'sd71;
                6'd12: sine_lut=8'sd74;
                6'd13: sine_lut=8'sd77;
                6'd14: sine_lut=8'sd78;
                6'd15: sine_lut=8'sd80;
                6'd16: sine_lut=8'sd80;
                6'd17: sine_lut=8'sd80;
                6'd18: sine_lut=8'sd78;
                6'd19: sine_lut=8'sd77;
                6'd20: sine_lut=8'sd74;
                6'd21: sine_lut=8'sd71;
                6'd22: sine_lut=8'sd67;
                6'd23: sine_lut=8'sd62;
                6'd24: sine_lut=8'sd57;
                6'd25: sine_lut=8'sd51;
                6'd26: sine_lut=8'sd44;
                6'd27: sine_lut=8'sd38;
                6'd28: sine_lut=8'sd31;
                6'd29: sine_lut=8'sd23;
                6'd30: sine_lut=8'sd16;
                6'd31: sine_lut=8'sd8;
                6'd32: sine_lut=8'sd0;
                6'd33: sine_lut= -8'sd8;
                6'd34: sine_lut= -8'sd16;
                6'd35: sine_lut= -8'sd23;
                6'd36: sine_lut= -8'sd31;
                6'd37: sine_lut= -8'sd38;
                6'd38: sine_lut= -8'sd44;
                6'd39: sine_lut= -8'sd51;
                6'd40: sine_lut= -8'sd57;
                6'd41: sine_lut= -8'sd62;
                6'd42: sine_lut= -8'sd67;
                6'd43: sine_lut= -8'sd71;
                6'd44: sine_lut= -8'sd74;
                6'd45: sine_lut= -8'sd77;
                6'd46: sine_lut= -8'sd78;
                6'd47: sine_lut= -8'sd80;
                6'd48: sine_lut= -8'sd80;
                6'd49: sine_lut= -8'sd80;
                6'd50: sine_lut= -8'sd78;
                6'd51: sine_lut= -8'sd77;
                6'd52: sine_lut= -8'sd74;
                6'd53: sine_lut= -8'sd71;
                6'd54: sine_lut= -8'sd67;
                6'd55: sine_lut= -8'sd62;
                6'd56: sine_lut= -8'sd57;
                6'd57: sine_lut= -8'sd51;
                6'd58: sine_lut= -8'sd44;
                6'd59: sine_lut= -8'sd38;
                6'd60: sine_lut= -8'sd31;
                6'd61: sine_lut= -8'sd23;
                6'd62: sine_lut= -8'sd16;
                6'd63: sine_lut= -8'sd8;
                default: sine_lut=8'sd0;
            endcase
        end
    endfunction

    // Single-cycle stimulus and self-checking reference comparison
    task step_and_check;
        input next_rst;
        input signed [DATA_WIDTH-1:0] next_sample;
        reg cmp_ref;
        begin
            rst=next_rst;
            sample_code=next_sample;
            #1;

            // Reference calculation using pre-posedge signals
            if (rst) begin
                exp_dm_bit=1'b0;
                exp_dm_valid=1'b0;
                exp_tx_level={DATA_WIDTH{1'b0}};
                exp_rx_level={DATA_WIDTH{1'b0}};
                prev_tx_level={DATA_WIDTH{1'b0}};
            end else begin
                prev_tx_level=tx_level;
                cmp_ref=(sample_code>tx_level);
                exp_dm_bit=cmp_ref;
                exp_dm_valid=1'b1;
                exp_tx_level=calc_sat_step(tx_level, cmp_ref);
                if (dm_valid) begin
                    exp_rx_level=calc_sat_step(rx_level, dm_bit);
                end else begin
                    exp_rx_level=rx_level;
                end
            end

            @(posedge clk);
            #1;
            cycle_count=cycle_count+1;

            if (dm_bit!==exp_dm_bit) begin
                $display("[FAIL] Cycle %0d (%0s) @%0t: dm_bit Exp=%0b Got=%0b",
                         cycle_count, current_test_name, $time, exp_dm_bit, dm_bit);
                error_count=error_count+1;
            end
            if (dm_valid!==exp_dm_valid) begin
                $display("[FAIL] Cycle %0d (%0s) @%0t: dm_valid Exp=%0b Got=%0b",
                         cycle_count, current_test_name, $time, exp_dm_valid, dm_valid);
                error_count=error_count+1;
            end
            if (tx_level!==exp_tx_level) begin
                $display("[FAIL] Cycle %0d (%0s) @%0t: tx_level Exp=%0d Got=%0d",
                         cycle_count, current_test_name, $time, exp_tx_level, tx_level);
                error_count=error_count+1;
            end
            if (rx_level!==exp_rx_level) begin
                $display("[FAIL] Cycle %0d (%0s) @%0t: rx_level Exp=%0d Got=%0d",
                         cycle_count, current_test_name, $time, exp_rx_level, rx_level);
                error_count=error_count+1;
            end
            if (!rst&&(rx_level!==prev_tx_level)) begin
                $display("[FAIL] Cycle %0d (%0s) @%0t: 1-cycle latency mismatch prev_tx=%0d rx=%0d",
                         cycle_count, current_test_name, $time, prev_tx_level, rx_level);
                error_count=error_count+1;
            end
            if (tx_level>MAX_VAL||tx_level<MIN_VAL) begin
                $display("[FAIL] Cycle %0d (%0s) @%0t: tx_level out of signed bounds: %0d",
                         cycle_count, current_test_name, $time, tx_level);
                error_count=error_count+1;
            end
            if (rx_level>MAX_VAL||rx_level<MIN_VAL) begin
                $display("[FAIL] Cycle %0d (%0s) @%0t: rx_level out of signed bounds: %0d",
                         cycle_count, current_test_name, $time, rx_level);
                error_count=error_count+1;
            end

            @(negedge clk);
        end
    endtask

    task record_test_result;
        input [8*40-1:0] label;
        input integer err_before;
        begin
            total_tests=total_tests+1;
            if (error_count==err_before) begin
                passed_tests=passed_tests+1;
                $display("[PASS] %0s (cycles=%0d)", label, cycle_count);
            end else begin
                failed_tests=failed_tests+1;
                $display("[FAIL] %0s (%0d error(s))", label, error_count-err_before);
            end
        end
    endtask

    // TEST 1: Reset verification
    task run_test_1_reset;
        integer err_start;
        begin
            current_test_name="TEST 1: Reset Verification";
            err_start=error_count;

            step_and_check(1'b1, 8'sd0);
            step_and_check(1'b1, 8'sd100);
            step_and_check(1'b1,-8'sd100);
            step_and_check(1'b1, 8'sd45);

            if (tx_level!==8'sd0||rx_level!==8'sd0||dm_valid!==1'b0||dm_bit!==1'b0) begin
                $display("[FAIL] Reset output check failed");
                error_count=error_count+1;
            end
            record_test_result(current_test_name, err_start);
        end
    endtask

    // TEST 2: Increasing input
    task run_test_2_increasing;
        integer err_start;
        integer val;
        begin
            current_test_name="TEST 2: Increasing Input";
            err_start=error_count;
            for (val= -40; val<=60; val=val+2) begin
                step_and_check(1'b0, val[DATA_WIDTH-1:0]);
            end
            record_test_result(current_test_name, err_start);
        end
    endtask

    // TEST 3: Decreasing input
    task run_test_3_decreasing;
        integer err_start;
        integer val;
        begin
            current_test_name="TEST 3: Decreasing Input";
            err_start=error_count;
            for (val=60; val>= -60; val=val-2) begin
                step_and_check(1'b0, val[DATA_WIDTH-1:0]);
            end
            record_test_result(current_test_name, err_start);
        end
    endtask

    // TEST 4: Constant input
    task run_test_4_constant;
        integer err_start;
        integer i;
        begin
            current_test_name="TEST 4: Constant Input";
            err_start=error_count;
            for (i=0; i<30; i=i+1) begin
                step_and_check(1'b0, 8'sd36);
            end
            for (i=0; i<30; i=i+1) begin
                step_and_check(1'b0,-8'sd24);
            end
            record_test_result(current_test_name, err_start);
        end
    endtask

    // TEST 5: Triangular input
    task run_test_5_triangular;
        integer err_start;
        integer rep;
        integer val;
        begin
            current_test_name="TEST 5: Triangular Input";
            err_start=error_count;
            for (rep=0; rep<2; rep=rep+1) begin
                for (val= -64; val<=64; val=val+2) begin
                    step_and_check(1'b0, val[DATA_WIDTH-1:0]);
                end
                for (val=64; val>= -64; val=val-2) begin
                    step_and_check(1'b0, val[DATA_WIDTH-1:0]);
                end
            end
            record_test_result(current_test_name, err_start);
        end
    endtask

    // TEST 6: Sine input (deterministic LUT)
    task run_test_6_sine;
        integer err_start;
        integer rep;
        integer idx;
        begin
            current_test_name="TEST 6: Sine Input (LUT)";
            err_start=error_count;
            // Transition smoothly to 0 before sine wave
            for (idx=0; idx<20; idx=idx+1) begin
                step_and_check(1'b0, 8'sd0);
            end
            for (rep=0; rep<2; rep=rep+1) begin
                for (idx=0; idx<64; idx=idx+1) begin
                    step_and_check(1'b0, sine_lut(idx[5:0]));
                    step_and_check(1'b0, sine_lut(idx[5:0]));
                end
            end
            record_test_result(current_test_name, err_start);
        end
    endtask

    // TEST 7: Sudden positive change
    task run_test_7_sudden_pos;
        integer err_start;
        integer i;
        begin
            current_test_name="TEST 7: Sudden Positive Step";
            err_start=error_count;
            for (i=0; i<20; i=i+1) begin
                step_and_check(1'b0,-8'sd60);
            end
            for (i=0; i<45; i=i+1) begin
                step_and_check(1'b0, 8'sd90);
            end
            if (tx_level<8'sd86||rx_level<8'sd86) begin
                $display("[FAIL] Sudden positive step failed to converge near +90");
                error_count=error_count+1;
            end
            record_test_result(current_test_name, err_start);
        end
    endtask

    // TEST 8: Sudden negative change
    task run_test_8_sudden_neg;
        integer err_start;
        integer i;
        begin
            current_test_name="TEST 8: Sudden Negative Step";
            err_start=error_count;
            for (i=0; i<50; i=i+1) begin
                step_and_check(1'b0,-8'sd90);
            end
            if (tx_level> -8'sd86||rx_level> -8'sd86) begin
                $display("[FAIL] Sudden negative step failed to converge near -90");
                error_count=error_count+1;
            end
            record_test_result(current_test_name, err_start);
        end
    endtask

    // TEST 9: Positive saturation
    task run_test_9_pos_sat;
        integer err_start;
        integer i;
        reg hit_pos_max;
        begin
            current_test_name="TEST 9: Positive Saturation";
            err_start=error_count;
            hit_pos_max=1'b0;

            // Reset to aligned 0 so tx_level hits +124 -> +128 clamped to +127
            step_and_check(1'b1, 8'sd0);
            for (i=0; i<40; i=i+1) begin
                step_and_check(1'b0, MAX_VAL);
                if (tx_level===MAX_VAL) begin
                    hit_pos_max=1'b1;
                end
            end
            if (!hit_pos_max) begin
                $display("[FAIL] Positive saturation never reached +127");
                error_count=error_count+1;
            end
            record_test_result(current_test_name, err_start);
        end
    endtask

    // TEST 10: Negative saturation
    task run_test_10_neg_sat;
        integer err_start;
        integer i;
        reg hit_neg_min;
        begin
            current_test_name="TEST 10: Negative Saturation";
            err_start=error_count;
            hit_neg_min=1'b0;

            // Ramp all the way down from +127 (hits -125 -> -129 clamped to -128)
            for (i=0; i<75; i=i+1) begin
                step_and_check(1'b0, MIN_VAL);
                if (tx_level===MIN_VAL) begin
                    hit_neg_min=1'b1;
                end
            end
            if (!hit_neg_min) begin
                $display("[FAIL] Negative saturation never reached -128");
                error_count=error_count+1;
            end
            record_test_result(current_test_name, err_start);
        end
    endtask

    // TEST 11: Encoder-decoder tracking, dm_valid=0 hold, and STEP_SIZE=8 parameterization
    task run_test_11_tracking_and_param;
        integer err_start;
        integer i;
        reg signed [DATA_WIDTH-1:0] prev_tx_s8;
        reg signed [DATA_WIDTH-1:0] held_rx;
        begin
            current_test_name="TEST 11: Tracking & Param";
            err_start=error_count;

            // Verify primary DUT 1-cycle tracking across alternating steps
            for (i=0; i<30; i=i+1) begin
                step_and_check(1'b0, i[0]?8'sd50: -8'sd50);
            end

            // Verify standalone decoder holds rx_level when dm_valid = 0
            rst_dec_hold=1'b1;
            dm_valid_hold=1'b0;
            dm_bit_hold=1'b0;
            @(posedge clk); #1;
            @(negedge clk);

            rst_dec_hold=1'b0;
            dm_valid_hold=1'b1;
            dm_bit_hold=1'b1;
            repeat (3) begin
                @(posedge clk); #1;
                @(negedge clk);
            end
            held_rx=rx_level_hold;
            if (held_rx!==8'sd12) begin
                $display("[FAIL] Decoder hold setup expected 12, got %0d", held_rx);
                error_count=error_count+1;
            end
            dm_valid_hold=1'b0;
            dm_bit_hold=1'b0;
            repeat (4) begin
                @(posedge clk); #1;
                if (rx_level_hold!==held_rx) begin
                    $display("[FAIL] Decoder failed to hold rx_level when dm_valid=0: exp=%0d got=%0d",
                             held_rx, rx_level_hold);
                    error_count=error_count+1;
                end
                @(negedge clk);
            end

            // Verify STEP_SIZE=8 parameterized instance
            rst_s8=1'b1;
            sample_code_s8=8'sd0;
            @(posedge clk); #1;
            if (tx_level_s8!==8'sd0||rx_level_s8!==8'sd0||dm_valid_s8!==1'b0) begin
                $display("[FAIL] STEP_SIZE=8 reset check failed");
                error_count=error_count+1;
            end
            @(negedge clk);

            rst_s8=1'b0;
            sample_code_s8=MAX_VAL;
            for (i=0; i<25; i=i+1) begin
                prev_tx_s8=tx_level_s8;
                @(posedge clk); #1;
                if (rx_level_s8!==prev_tx_s8) begin
                    $display("[FAIL] STEP_SIZE=8 pos tracking error: prev_tx=%0d rx=%0d", prev_tx_s8, rx_level_s8);
                    error_count=error_count+1;
                end
                if (tx_level_s8>MAX_VAL||tx_level_s8<MIN_VAL) begin
                    $display("[FAIL] STEP_SIZE=8 pos saturation exceeded: %0d", tx_level_s8);
                    error_count=error_count+1;
                end
                @(negedge clk);
            end

            sample_code_s8=MIN_VAL;
            for (i=0; i<40; i=i+1) begin
                prev_tx_s8=tx_level_s8;
                @(posedge clk); #1;
                if (rx_level_s8!==prev_tx_s8) begin
                    $display("[FAIL] STEP_SIZE=8 neg tracking error: prev_tx=%0d rx=%0d", prev_tx_s8, rx_level_s8);
                    error_count=error_count+1;
                end
                if (tx_level_s8>MAX_VAL||tx_level_s8<MIN_VAL) begin
                    $display("[FAIL] STEP_SIZE=8 neg saturation exceeded: %0d", tx_level_s8);
                    error_count=error_count+1;
                end
                @(negedge clk);
            end

            record_test_result(current_test_name, err_start);
        end
    endtask

    // TEST 12: Reset recovery
    task run_test_12_reset_recovery;
        integer err_start;
        integer i;
        begin
            current_test_name="TEST 12: Reset Recovery";
            err_start=error_count;

            for (i=0; i<20; i=i+1) begin
                step_and_check(1'b0, 8'sd64);
            end
            step_and_check(1'b1, 8'sd64);
            step_and_check(1'b1,-8'sd64);
            if (tx_level!==8'sd0||rx_level!==8'sd0||dm_valid!==1'b0||dm_bit!==1'b0) begin
                $display("[FAIL] Reset recovery failed to clear state");
                error_count=error_count+1;
            end
            for (i=0; i<20; i=i+1) begin
                step_and_check(1'b0, 8'sd52);
            end
            for (i=0; i<24; i=i+1) begin
                step_and_check(1'b0,-8'sd36);
            end
            record_test_result(current_test_name, err_start);
        end
    endtask

    // Optional live signal monitor for key transitions
    initial begin
        $monitor("t=%0t rst=%0b sample=%0d dm_valid=%0b dm_bit=%0b tx=%0d rx=%0d",
                 $time, rst, sample_code, dm_valid, dm_bit, tx_level, rx_level);
    end

    // Main simulation flow
    initial begin
        $dumpfile("waveforms/delta_codec.vcd");
        $dumpvars(0, tb_delta_codec);

        rst=1'b1;
        sample_code=8'sd0;
        rst_s8=1'b1;
        sample_code_s8=8'sd0;
        rst_dec_hold=1'b1;
        dm_bit_hold=1'b0;
        dm_valid_hold=1'b0;
        exp_dm_bit=1'b0;
        exp_dm_valid=1'b0;
        exp_tx_level=8'sd0;
        exp_rx_level=8'sd0;
        prev_tx_level=8'sd0;

        total_tests=0;
        passed_tests=0;
        failed_tests=0;
        error_count=0;
        cycle_count=0;
        current_test_name="Init";

        $display("============================================================");
        $display("  Pure Verilog Delta Modulation Codec Testbench");
        $display("  DATA_WIDTH=%0d, STEP_SIZE=%0d, MAX=%0d, MIN=%0d",
                 DATA_WIDTH, STEP_SIZE, MAX_VAL, MIN_VAL);
        $display("============================================================");

        run_test_1_reset;
        $monitoroff;
        run_test_2_increasing;
        run_test_3_decreasing;
        run_test_4_constant;
        run_test_5_triangular;
        run_test_6_sine;
        run_test_7_sudden_pos;
        run_test_8_sudden_neg;
        run_test_9_pos_sat;
        run_test_10_neg_sat;
        run_test_11_tracking_and_param;
        run_test_12_reset_recovery;

        $display("============================================================");
        $display("  Total Clock Cycles Checked : %0d", cycle_count);
        $display("  Total Tests                : %0d", total_tests);
        $display("  Passed Tests               : %0d", passed_tests);
        $display("  Failed Tests               : %0d", failed_tests);
        $display("  Total Errors               : %0d", error_count);
        if (error_count==0&&failed_tests==0) begin
            $display("  FINAL SIMULATION STATUS    : PASS");
        end else begin
            $display("  FINAL SIMULATION STATUS    : FAIL");
        end
        $display("============================================================");

        $finish;
    end

endmodule
