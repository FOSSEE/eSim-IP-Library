`timescale 1ns / 1ps
`default_nettype none

module tb_dsp_iir_biquad;

    localparam integer WIDTH      = 16;
    localparam integer ACC_W      = 40;
    localparam integer CLK_PERIOD = 10;

    reg  clk;
    reg  rst_n;
    reg  coeff_wr_en;
    reg  [2:0]        coeff_wr_addr;
    reg  [WIDTH-1:0]  coeff_wr_data;
    reg  sample_valid;
    reg  [WIDTH-1:0]  sample_in;
    wire sample_out_valid;
    wire [WIDTH-1:0]  sample_out;

// OLD (with parameter override):
// dsp_iir_biquad #(.WIDTH(WIDTH), .ACC_W(ACC_W)) dut (

// NEW (no override — top module is now flat):
    dsp_iir_biquad dut (
        .clk(clk), .rst_n(rst_n),
        .coeff_wr_en(coeff_wr_en),
        .coeff_wr_addr(coeff_wr_addr),
        .coeff_wr_data(coeff_wr_data),
        .sample_valid(sample_valid),
        .sample_in(sample_in),
        .sample_out_valid(sample_out_valid),
        .sample_out(sample_out)
    );

    initial clk = 1'b0;
    always #(CLK_PERIOD/2) clk = ~clk;

    integer errors = 0;
    integer i;

    // ------------------------------------------------------------------
    //  Coefficient load helper
    // ------------------------------------------------------------------
    task load_coeff;
        input [2:0]       a;
        input [WIDTH-1:0] d;
        begin
            @(negedge clk);
            coeff_wr_en   = 1'b1;
            coeff_wr_addr = a;
            coeff_wr_data = d;
            @(posedge clk);
            @(negedge clk);
            coeff_wr_en   = 1'b0;
        end
    endtask

    // ------------------------------------------------------------------
    //  Flush helper: push N zero samples through the filter to decay
    //  any residual state to zero. After ~16 samples a pole-at-0.5
    //  filter's state is numerically zero in Q1.15.
    // ------------------------------------------------------------------
    task flush;
        input integer n;
        integer j;
        begin
            for (j = 0; j < n; j = j + 1) begin
                @(negedge clk);
                sample_valid = 1'b1;
                sample_in    = 16'h0000;
                @(posedge clk);
                @(negedge clk);
                sample_valid = 1'b0;
                sample_in    = 16'h0000;
                @(posedge clk);
            end
        end
    endtask

    // ------------------------------------------------------------------
    //  Push one sample; capture output 2 cycles later
    // ------------------------------------------------------------------
    reg [WIDTH-1:0] y_got;
    reg             y_valid_got;

    task push_and_check;
        input [WIDTH-1:0] x;
        input [WIDTH-1:0] y_expected;
        input integer     id;
        begin
            @(negedge clk);
            sample_valid = 1'b1;
            sample_in    = x;
            @(posedge clk);
            @(negedge clk);
            sample_valid = 1'b0;
            sample_in    = {WIDTH{1'b0}};
            @(posedge clk);
            #1;
            y_got       = sample_out;
            y_valid_got = sample_out_valid;
            if (y_got !== y_expected || y_valid_got !== 1'b1) begin
                $display("[FAIL] id=%0d  y=%h (exp %h)  valid=%b",
                         id, y_got, y_expected, y_valid_got);
                errors = errors + 1;
            end else begin
                $display("[ ok ] id=%0d  y=%h  valid=1", id, y_got);
            end
        end
    endtask

    // ------------------------------------------------------------------
    initial begin
        rst_n          = 1'b0;
        coeff_wr_en    = 1'b0;
        coeff_wr_addr  = 3'd0;
        coeff_wr_data  = 16'd0;
        sample_valid   = 1'b0;
        sample_in      = 16'd0;

        // -------- Reset --------
        repeat (3) @(posedge clk);
        #1;
        if (sample_out !== 16'd0 || sample_out_valid !== 1'b0) begin
            $display("[FAIL] id=RESET  out=%h valid=%b",
                     sample_out, sample_out_valid);
            errors = errors + 1;
        end else begin
            $display("[ ok ] id=RESET  out=0000 valid=0");
        end
        rst_n = 1'b1;
        @(negedge clk);

        // -------- Load filter: y[n] = 0.5·x[n] + 0.5·y[n-1] --------
        load_coeff(3'd0, 16'h4000);   // b0 = +0.5
        load_coeff(3'd1, 16'h0000);   // b1 = 0
        load_coeff(3'd2, 16'h0000);   // b2 = 0
        load_coeff(3'd3, 16'hC000);   // a1 = −0.5
        load_coeff(3'd4, 16'h0000);   // a2 = 0

        // ============================================================
        //  IMPULSE TEST  (state starts at zero after reset + coeff load)
        // ============================================================
        $display("--- Impulse response ---");
        push_and_check(16'h4000, 16'h2000, 100);
        push_and_check(16'h0000, 16'h1000, 101);
        push_and_check(16'h0000, 16'h0800, 102);
        push_and_check(16'h0000, 16'h0400, 103);
        push_and_check(16'h0000, 16'h0200, 104);
        push_and_check(16'h0000, 16'h0100, 105);
        push_and_check(16'h0000, 16'h0080, 106);
        push_and_check(16'h0000, 16'h0040, 107);

        // ---- FLUSH: decay impulse tail to zero ----
        flush(16);

        // ============================================================
        //  STEP TEST  (state now zero)
        // ============================================================
        $display("--- Step response ---");
        push_and_check(16'h4000, 16'h2000, 200);
        push_and_check(16'h4000, 16'h3000, 201);
        push_and_check(16'h4000, 16'h3800, 202);
        push_and_check(16'h4000, 16'h3C00, 203);
        push_and_check(16'h4000, 16'h3E00, 204);
        push_and_check(16'h4000, 16'h3F00, 205);
        push_and_check(16'h4000, 16'h3F80, 206);

        // ---- FLUSH: clear step residual before coefficient reload ----
        flush(16);

        // ============================================================
        //  COEFFICIENT RELOAD TEST
        //  Reload to pure gain (no feedback): y[n] = 0.25·x[n]
        // ============================================================
        $display("--- Coefficient reload ---");
        load_coeff(3'd0, 16'h2000);   // b0: 0.5 → 0.25
        load_coeff(3'd1, 16'h0000);   // b1: 0
        load_coeff(3'd2, 16'h0000);   // b2: 0
        load_coeff(3'd3, 16'h0000);   // a1: −0.5 → 0  (kill feedback)
        load_coeff(3'd4, 16'h0000);   // a2: 0

        // Flush after reload (coefficient changeover leaves a one-sample
        // transient, and residual state from the previous config may linger)
        flush(16);

        // New impulse: y[0] = 0.25 × 0.5 = 0.125 = 0x1000
        // Next sample: y[1] = 0 (no feedback, x=0)
        push_and_check(16'h4000, 16'h1000, 300);
        push_and_check(16'h0000, 16'h0000, 301);

        // ============================================================
        //  RESET TEST
        // ============================================================
        $display("--- Mid-stream reset ---");
        @(negedge clk);
        rst_n = 1'b0;
        @(posedge clk);
        #1;
        if (sample_out !== 16'd0 || sample_out_valid !== 1'b0) begin
            $display("[FAIL] id=RESET2 out=%h valid=%b",
                     sample_out, sample_out_valid);
            errors = errors + 1;
        end else begin
            $display("[ ok ] id=RESET2 out=0000 valid=0");
        end
        rst_n = 1'b1;

        // -------- Summary --------
        if (errors == 0)
            $display("\n===== ALL BIQUAD TOP-LEVEL TESTS PASSED =====");
        else
            $display("\n===== %0d TEST(S) FAILED =====", errors);
        $finish;
    end

    initial begin
        #200000;
        $display("TIMEOUT");
        $finish;
    end

endmodule

`default_nettype wire