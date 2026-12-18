`timescale 1ns/1ps

module tb_rgb2ycbcr;
    reg clk;
    reg rst;
    reg [7:0] R;
    reg [7:0] G;
    reg [7:0] B;
    
    wire [7:0] Y;
    wire [7:0] Cb;
    wire [7:0] Cr;
    
    rgb2ycbcr uut (
        .clk(clk),
        .rst(rst),
        .R(R),
        .G(G),
        .B(B),
        .Y(Y),
        .Cb(Cb),
        .Cr(Cr)
    );
    
    always #5 clk = ~clk;
    
    initial begin
        // Initialize Inputs
        clk = 0;
        rst = 1;
        R = 0; G = 0; B = 0;
        
        // Wait for global reset
        #10 rst = 0;
        
        // Test Case 1: White
        R = 255; G = 255; B = 255;
        #10;
        $display("Time=%0t | R=%d G=%d B=%d | Y=%d Cb=%d Cr=%d (Expected: Y=255, Cb=128, Cr=128)", $time, R, G, B, Y, Cb, Cr);
        
        // Test Case 2: Black
        R = 0; G = 0; B = 0;
        #10;
        $display("Time=%0t | R=%d G=%d B=%d | Y=%d Cb=%d Cr=%d (Expected: Y=0, Cb=128, Cr=128)", $time, R, G, B, Y, Cb, Cr);
        
        // Test Case 3: Red
        R = 255; G = 0; B = 0;
        #10;
        $display("Time=%0t | R=%d G=%d B=%d | Y=%d Cb=%d Cr=%d (Expected: Y=76, Cb=84, Cr=255)", $time, R, G, B, Y, Cb, Cr);
        
        // Test Case 4: Green
        R = 0; G = 255; B = 0;
        #10;
        $display("Time=%0t | R=%d G=%d B=%d | Y=%d Cb=%d Cr=%d (Expected: Y=150, Cb=43, Cr=21)", $time, R, G, B, Y, Cb, Cr);
        
        // Test Case 5: Blue
        R = 0; G = 0; B = 255;
        #10;
        $display("Time=%0t | R=%d G=%d B=%d | Y=%d Cb=%d Cr=%d (Expected: Y=29, Cb=255, Cr=107)", $time, R, G, B, Y, Cb, Cr);

        #10 $finish;
    end
    
    // Create waveform dump for eSim / Makerchip / GTKWave
    initial begin
        $dumpfile("rgb2ycbcr.vcd");
        $dumpvars(0, tb_rgb2ycbcr);
    end
endmodule
