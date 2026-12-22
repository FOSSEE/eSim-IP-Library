`timescale 1ns/1ps
module i2srx434 (
 input wire bclk,input wire rst_n,input wire ws,input wire sd,
 output wire [15:0] left_sample,output wire [15:0] right_sample,
 output wire left_valid,output wire right_valid
);
 i2s_receiver_impl #(.WIDTH(16)) core(.bclk(bclk),.rst_n(rst_n),.ws(ws),.sd(sd),.left_sample(left_sample),.right_sample(right_sample),.left_valid(left_valid),.right_valid(right_valid));
endmodule

// I2S stereo receiver. Samples SD on BCLK rising edges; MSB follows a WS transition by one bit clock.
// NgVeri imports a single file named for the top module.
/* verilator lint_off DECLFILENAME */
module i2s_receiver_impl #(parameter integer WIDTH=16) (
/* verilator lint_on DECLFILENAME */
 input wire bclk,input wire rst_n,input wire ws,input wire sd,
 output reg signed [WIDTH-1:0] left_sample,output reg signed [WIDTH-1:0] right_sample,
 output reg left_valid,output reg right_valid
);
 // The WS transition and the previous word's last bit can share an edge.
 // Count only the first WIDTH bits of a slot and ignore any remaining padding.
 localparam COUNT_BITS = $clog2(WIDTH + 1);
 localparam [COUNT_BITS-1:0] FULL = WIDTH[COUNT_BITS-1:0];
 reg ws_prev;
 reg [COUNT_BITS-1:0] bit_count;
 reg [WIDTH-2:0] shift;
 wire [WIDTH-1:0] word_in = {shift, sd};

 always @(posedge bclk or negedge rst_n) begin
  if (!rst_n) begin
   ws_prev <= 0;
   bit_count <= 0;
   shift <= 0;
   left_sample <= 0;
   right_sample <= 0;
   left_valid <= 0;
   right_valid <= 0;
  end else begin
   left_valid <= 0;
   right_valid <= 0;
   ws_prev <= ws;

   if (bit_count == FULL - 1'b1) begin
    if (!ws_prev) begin
     left_sample <= word_in;
     left_valid <= 1;
    end else begin
     right_sample <= word_in;
     right_valid <= 1;
    end
   end

   if (ws != ws_prev) begin
    bit_count <= 0;
    shift <= 0;
   end else if (bit_count < FULL) begin
    bit_count <= bit_count + 1'b1;
    shift <= word_in[WIDTH-2:0];
   end
  end
 end
endmodule
