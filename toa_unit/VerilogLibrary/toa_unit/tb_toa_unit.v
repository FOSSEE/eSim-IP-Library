`timescale 1ns / 1ps

module tb_toa_unit;

    reg         clk;
    reg         rst_n;
    reg         enable;
    reg         clear_status;
    reg         tx_trig;
    reg  [11:0] rx_mag;
    reg  [11:0] thresh_cfg;
    reg  [15:0] min_toa_cfg;
    reg  [15:0] max_toa_cfg;

    wire [15:0] toa_counts;
    wire [11:0] peak_mag_latch;
    wire        toa_valid;
    wire        timeout_err;
    wire        armed;

    toa_unit dut (
        .clk(clk),
        .rst_n(rst_n),
        .enable(enable),
        .clear_status(clear_status),
        .tx_trig(tx_trig),
        .rx_mag(rx_mag),
        .thresh_cfg(thresh_cfg),
        .min_toa_cfg(min_toa_cfg),
        .max_toa_cfg(max_toa_cfg),
        .toa_counts(toa_counts),
        .peak_mag_latch(peak_mag_latch),
        .toa_valid(toa_valid),
        .timeout_err(timeout_err),
        .armed(armed)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    task send_tx_trig;
        begin
            @(negedge clk);
            tx_trig = 1'b1;
            @(negedge clk);
            tx_trig = 1'b0;
        end
    endtask

    task wait_cycles;
        input integer n;
        integer k;
        begin
            for (k = 0; k < n; k = k + 1) begin
                @(posedge clk);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_toa_unit.vcd");
        $dumpvars(0, tb_toa_unit);

        rst_n        = 1'b0;
        enable       = 1'b0;
        clear_status = 1'b0;
        tx_trig      = 1'b0;
        rx_mag       = 12'd50;
        thresh_cfg   = 12'd250;
        min_toa_cfg  = 16'd10;
        max_toa_cfg  = 16'd200;

        wait_cycles(3);
        rst_n  = 1'b1;
        enable = 1'b1;
        wait_cycles(2);

        // TC1: Normal echo at 45 clocks
        $display("--- TC1: Normal Echo Arrival (Expected TOA ~ 45) ---");
        send_tx_trig();
        wait_cycles(45);
        rx_mag = 12'd600;
        @(posedge clk);
        rx_mag = 12'd60;
        wait_cycles(2);
        $display("T=%0t | TC1 Result: valid=%b err=%b armed=%b toa_counts=%0d peak=%0d",
                 $time, toa_valid, timeout_err, armed, toa_counts, peak_mag_latch);

        // TC2: Early clutter at 5 clocks (< min_toa_cfg=10)
        $display("--- TC2: Early Clutter Blanked (Expected valid=0) ---");
        send_tx_trig();
        wait_cycles(5);
        rx_mag = 12'd900;
        @(posedge clk);
        rx_mag = 12'd70;
        wait_cycles(20);
        $display("T=%0t | TC2 Result: valid=%b err=%b armed=%b toa_counts=%0d peak=%0d",
                 $time, toa_valid, timeout_err, armed, toa_counts, peak_mag_latch);

        // TC3: Below-threshold noise (180 < 250)
        $display("--- TC3: Below-Threshold Noise (Expected valid=0) ---");
        send_tx_trig();
        wait_cycles(30);
        rx_mag = 12'd180;
        wait_cycles(5);
        rx_mag = 12'd50;
        wait_cycles(15);
        $display("T=%0t | TC3 Result: valid=%b err=%b armed=%b toa_counts=%0d peak=%0d",
                 $time, toa_valid, timeout_err, armed, toa_counts, peak_mag_latch);

        // TC4: Far target echo at 120 clocks
        $display("--- TC4: Far Target Echo (Expected TOA ~ 120) ---");
        send_tx_trig();
        wait_cycles(120);
        rx_mag = 12'd520;
        @(posedge clk);
        rx_mag = 12'd40;
        wait_cycles(2);
        $display("T=%0t | TC4 Result: valid=%b err=%b armed=%b toa_counts=%0d peak=%0d",
                 $time, toa_valid, timeout_err, armed, toa_counts, peak_mag_latch);

        // TC5: Range window timeout
        $display("--- TC5: Range Window Timeout (Expected timeout_err=1) ---");
        max_toa_cfg = 16'd60;
        send_tx_trig();
        wait_cycles(65);
        $display("T=%0t | TC5 Result: valid=%b err=%b armed=%b toa_counts=%0d peak=%0d",
                 $time, toa_valid, timeout_err, armed, toa_counts, peak_mag_latch);

        // TC6: Mid-window reset check
        $display("--- TC6: Mid-Window Reset Check ---");
        max_toa_cfg = 16'd200;
        send_tx_trig();
        wait_cycles(18);
        rst_n = 1'b0;
        wait_cycles(2);
        rst_n = 1'b1;
        wait_cycles(2);
        $display("T=%0t | TC6 After Reset: valid=%b err=%b armed=%b toa_counts=%0d peak=%0d",
                 $time, toa_valid, timeout_err, armed, toa_counts, peak_mag_latch);

        $display("=== ALL TOA TEST CASES COMPLETED ===");
        $finish;
    end

endmodule