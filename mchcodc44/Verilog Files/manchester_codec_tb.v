`timescale 1ns / 1ps

module manchester_codec_tb();

    reg clk;
    reg rst_n;
    
    // Encoder signals
    reg valid_in;
    reg data_in;
    wire m_out;
    wire tx_req;
    
    // Decoder signals
    wire data_out;
    wire data_valid;
    
    // Instantiate Encoder
    manchester_encoder u_encoder (
        .clk(clk),
        .rst_n(rst_n),
        .data_in(data_in),
        .valid_in(valid_in),
        .m_out(m_out),
        .tx_req(tx_req)
    );
    
    // Instantiate Decoder
    manchester_decoder u_decoder (
        .clk(clk),
        .rst_n(rst_n),
        .m_in(m_out), // Loopback encoder output to decoder input
        .data_out(data_out),
        .data_valid(data_valid)
    );
    
    // Clock generation: 16x baud rate
    // Let's assume bit period is 1600ns (baud = 625 kHz)
    // Then clk period is 100ns (freq = 10 MHz)
    initial clk = 0;
    always #50 clk = ~clk; 
    
    // Test data array to send
    // We send 8'hA3 = 10100011
    // The first bit must be '1' to act as a preamble so the decoder 
    // correctly identifies the mid-bit transition from an idle '0' line.
    reg [7:0] test_data = 8'hA3; 
    integer i;

    initial begin
        // Initialize inputs
        rst_n = 0;
        valid_in = 0;
        data_in = 0;
        
        // Reset sequence
        #200;
        rst_n = 1;
        #200;
        
        $display("-----------------------------------------");
        $display("Starting Manchester Codec Simulation...");
        $display("Data to transmit: %b", test_data);
        $display("-----------------------------------------");

        // Start transmission
        valid_in = 1;
        
        // Send the MSB (Bit 7) first
        data_in = test_data[7];
        @(posedge clk); // Wait for the encoder to register the first valid_in
        
        // Send the remaining bits
        for (i = 6; i >= 0; i = i - 1) begin
            // Wait for encoder to request the next bit
            @(posedge tx_req);
            data_in = test_data[i];
        end
        
        // Wait for the final bit to finish encoding
        @(posedge tx_req);
        valid_in = 0; // End transmission
        data_in = 0;
        
        // Wait for decoder to process the last bit and timeout back to idle
        #5000;
        
        $display("-----------------------------------------");
        $display("Simulation Complete.");
        $display("-----------------------------------------");
        $finish;
    end

    // Monitor decoder output
    always @(posedge clk) begin
        if (data_valid) begin
            $display("Time: %0t ns | Decoded Bit Received: %b", $time, data_out);
        end
    end
    
    // Dump waves for eSim/GTKWave
    initial begin
        $dumpfile("manchester_codec.vcd");
        $dumpvars(0, manchester_codec_tb);
    end

endmodule
