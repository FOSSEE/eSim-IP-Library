`timescale 1ns/1ps

module sent2_sequence_tb;

    reg clk;
    reg reset;

    // Fixed inputs
    wire [3:0] status_in = 4'h3;

    // Interconnects
    wire [23:0] sensor_data;
    wire [1:0]  test_case;
    wire        sequence_done;

    wire        sent_line;
    wire [3:0]  decoded_status;
    wire [23:0] decoded_data;
    wire [3:0]  transmitted_crc;
    wire [3:0]  received_crc;
    wire        data_valid;
    wire        crc_ok;
    wire        timing_error;
    wire        sync_detected;

    // Clock generation (50 MHz)
    initial begin
        clk = 0;
        forever #10 clk = ~clk;
    end

    // Sequence Generator
    sent2_sequence_generator u_seq_gen (
        .clk(clk),
        .reset(reset),
        .data_valid(data_valid),
        .sensor_data_out(sensor_data),
        .test_case(test_case),
        .sequence_done(sequence_done)
    );

    // SENT Top
    sent2_top #(
        .TICK_CLKS(10)
    ) u_sent_top (
        .clk(clk),
        .reset(reset),
        .status_in(status_in),
        .sensor_data_in(sensor_data),
        .sent_line(sent_line),
        .decoded_status(decoded_status),
        .decoded_data(decoded_data),
        .transmitted_crc(transmitted_crc),
        .received_crc(received_crc),
        .data_valid(data_valid),
        .crc_ok(crc_ok),
        .timing_error(timing_error),
        .sync_detected(sync_detected)
    );

    // Monitor logic
    reg [23:0] expected_data;

    always @(posedge clk) begin
        if (data_valid) begin
            // Check based on the current test case (before it advances on the NEXT clock edge)
            case (test_case)
                2'd1: expected_data = 24'h2A9C63;
                2'd2: expected_data = 24'h1357B9;
                2'd3: expected_data = 24'hF0A5C3;
                default: expected_data = 24'h0;
            endcase

            $display("--- Frame Completed ---");
            $display("Time: %0t", $time);
            $display("Test Case: %0d", test_case);
            $display("Expected Data : %06x", expected_data);
            $display("Decoded Data  : %06x", decoded_data);
            $display("Decoded Status: %01x", decoded_status);
            $display("CRC OK        : %0b", crc_ok);
            $display("Timing Error  : %0b", timing_error);
            
            if (decoded_data === expected_data && decoded_status === status_in && crc_ok === 1'b1 && timing_error === 1'b0) begin
                $display("Result: PASS");
            end else begin
                $display("Result: FAIL");
            end
            $display("-----------------------");
        end
    end

    // Simulation control
    initial begin
        $dumpfile("sent2_sequence.vcd");
        $dumpvars(0, sent2_sequence_tb);

        reset = 1;
        #100;
        reset = 0;

        // Wait until sequence is done and allow time for the last valid pulse check
        wait(sequence_done == 1'b1);
        #1000;
        $display("All sequences completed. Ending simulation.");
        $finish;
    end

    // Timeout
    initial begin
        #50000000;
        $display("Simulation timeout!");
        $finish;
    end

endmodule
