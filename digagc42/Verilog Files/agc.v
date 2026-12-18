module agc (
    input clk,
    input rst,
    input signed [7:0] xin,
    input [7:0] target,
    output signed [7:0] yout,
    output reg [7:0] gain
);
    // Simple Digital Automatic Gain Control (AGC) - 8 Bit Version
    // yout = xin * gain
    // err = target - abs(yout)
    // gain = gain + mu * err
    
    // gain is treated as an unsigned fixed-point number with 4 fractional bits.
    // xin is 8-bit signed, gain is padded to 9-bit signed for proper signed multiplication
    wire signed [16:0] mult_out = xin * $signed({1'b0, gain}); 
    
    // Scale back output by 4 bits (since gain has 4 fractional bits)
    wire signed [16:0] scaled_out = mult_out >>> 4;
    
    // Saturate to 8-bit signed (-128 to +127) to prevent wrap-around
    assign yout = (scaled_out > 127) ? 8'd127 : 
                  (scaled_out < -128) ? -8'd128 : 
                  scaled_out[7:0];
    
    // Compute absolute value of output
    wire [7:0] abs_yout = (yout[7]) ? -yout : yout;
    
    // Compute error
    wire signed [8:0] err = target - abs_yout;
    
    // Multiply error by step size mu (mu = 1/8, implemented as arithmetic shift right by 3)
    wire signed [8:0] gain_update = err >>> 3; 
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            gain <= 8'h10; // Initial gain = 1.0 (with 4 fractional bits: 0001_0000)
        end else begin
            // Prevent gain from going negative
            if ($signed({1'b0, gain} + gain_update) < 0) begin
                gain <= 8'h00;
            end else begin
                gain <= gain + gain_update;
            end
        end
    end
endmodule
