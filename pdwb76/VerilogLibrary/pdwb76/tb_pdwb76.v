`timescale 1ns/1ps

module pdwb76_tb;

reg clk;
reg rst;
reg pulse_valid;

reg [31:0] toa_in;
reg [15:0] pw_in;
reg [15:0] freq_in;
reg [11:0] amplitude_in;

wire [75:0] pdw_out;
wire pdw_valid;

integer errors;

pdwb76 DUT (
    .clk(clk),
    .rst(rst),
    .pulse_valid(pulse_valid),

    .toa_in(toa_in),
    .pw_in(pw_in),
    .freq_in(freq_in),
    .amplitude_in(amplitude_in),

    .pdw_out(pdw_out),
    .pdw_valid(pdw_valid)
);

always #5 clk = ~clk;

initial
begin

    clk = 0;
    rst = 1;
    pulse_valid = 0;

    toa_in = 0;
    pw_in = 0;
    freq_in = 0;
    amplitude_in = 0;

    errors = 0;

    #20;
    rst = 0;

    // TEST 1

    @(negedge clk);

    toa_in = 32'h12345678;
    pw_in = 16'h00A5;
    freq_in = 16'h1234;
    amplitude_in = 12'hABC;

    pulse_valid = 1;

    @(posedge clk);
    #1;

    if (pdw_valid &&
        pdw_out == {32'h12345678,
                    16'h00A5,
                    16'h1234,
                    12'hABC})
    begin
        $display("TEST 1 PASSED");
    end
    else
    begin
        $display("TEST 1 FAILED");
        errors = errors + 1;
    end

    @(negedge clk);
    pulse_valid = 0;

    @(posedge clk);
    #1;

    if (pdw_valid == 0 &&
        pdw_out == {32'h12345678,
                    16'h00A5,
                    16'h1234,
                    12'hABC})
    begin
        $display("TEST 2 PASSED");
    end
    else
    begin
        $display("TEST 2 FAILED");
        errors = errors + 1;
    end

    // TEST 3

    @(negedge clk);

    toa_in = 32'hDEADBEEF;
    pw_in = 16'h5678;
    freq_in = 16'hABCD;
    amplitude_in = 12'h123;

    pulse_valid = 1;

    @(posedge clk);
    #1;

    if (pdw_valid &&
        pdw_out == {32'hDEADBEEF,
                    16'h5678,
                    16'hABCD,
                    12'h123})
    begin
        $display("TEST 3 PASSED");
    end
    else
    begin
        $display("TEST 3 FAILED");
        errors = errors + 1;
    end

    @(negedge clk);
    pulse_valid = 0;

    // FINAL RESULT

    #10;

    if (errors == 0)
        $display("ALL TESTS PASSED");
    else
        $display("TESTS FAILED: %0d", errors);

    $finish;

end

endmodule