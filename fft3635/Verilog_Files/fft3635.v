`timescale 1ns/1ps
// Fixed 16-bit eSim/NgVeri top-level; pin widths avoid parameter expressions in the model interface.
module fft3635 (
 input wire clk,input wire rst_n,input wire in_valid,output wire in_ready,
 input wire [15:0] in_real,input wire [15:0] in_imag,
 output wire out_valid,input wire out_ready,
 output wire [15:0] out_real,output wire [15:0] out_imag,output wire out_last
);
 fft_core_impl #(.DATA_WIDTH(16)) core(.clk(clk),.rst_n(rst_n),.in_valid(in_valid),.in_ready(in_ready),.in_real(in_real),.in_imag(in_imag),.out_valid(out_valid),.out_ready(out_ready),.out_real(out_real),.out_imag(out_imag),.out_last(out_last));
endmodule

// Fixed 8-point, frame-based radix-2 DIT FFT. Signed input/output, 1/N scaling.
// NgVeri imports a single file named for the top module.
/* verilator lint_off DECLFILENAME */
module fft_core_impl #(parameter integer DATA_WIDTH=16) (
/* verilator lint_on DECLFILENAME */
 input wire clk,input wire rst_n,
 input wire in_valid,output wire in_ready,input wire signed [DATA_WIDTH-1:0] in_real,input wire signed [DATA_WIDTH-1:0] in_imag,
 output wire out_valid,input wire out_ready,output wire signed [DATA_WIDTH-1:0] out_real,output wire signed [DATA_WIDTH-1:0] out_imag,output wire out_last
);
 localparam COLLECT=2'd0,CALCULATE=2'd1,OUTPUT=2'd2;
 reg [1:0] state;
 reg signed [DATA_WIDTH-1:0] mem_real[0:7],mem_imag[0:7];
 reg [2:0] input_count,stage,group_index,j_index,output_index;
 reg signed [15:0] tw_real,tw_imag;
 // Stage 0/1/2 pairs samples separated by 1/2/4 positions.
 wire [2:0] half_span = 3'd1 << stage;
 wire [2:0] groups = 3'd4 >> stage;
 wire [2:0] index0 = (group_index << (stage + 1'b1)) + j_index;
 wire [2:0] index1 = index0 + half_span;
 wire [2:0] tw_index = j_index << (3'd2 - stage);
 reg signed [DATA_WIDTH+16:0] product_real,product_imag;
 reg signed [DATA_WIDTH-1:0] upper_real,upper_imag,lower_real,lower_imag;
 wire signed [DATA_WIDTH-1:0] ar=mem_real[index0];
 wire signed [DATA_WIDTH-1:0] ai=mem_imag[index0];
 wire signed [DATA_WIDTH-1:0] br=mem_real[index1];
 wire signed [DATA_WIDTH-1:0] bi=mem_imag[index1];
 // Keep both inputs signed and as wide as the complex product.
 wire signed [DATA_WIDTH+16:0] ar_wide = {{17{ar[DATA_WIDTH-1]}},ar};
 wire signed [DATA_WIDTH+16:0] ai_wide = {{17{ai[DATA_WIDTH-1]}},ai};

 // Divide by two, retaining DATA_WIDTH bits with the original wrap behavior.
 function signed [DATA_WIDTH-1:0] half_scaled;
  input signed [DATA_WIDTH+16:0] value;
  reg [15:0] unused_guard;
  reg unused_lsb;
  begin
   {unused_guard,half_scaled,unused_lsb} = value;
  end
 endfunction
 integer addr;
 function [2:0] bit_reverse3(input [2:0] x);begin bit_reverse3={x[0],x[1],x[2]};end endfunction
 always @* begin
  case(tw_index)
   0:begin tw_real=16'sd32767;tw_imag=16'sd0;end
   1:begin tw_real=16'sd23170;tw_imag=-16'sd23170;end
   2:begin tw_real=16'sd0;tw_imag=-16'sd32768;end
   3:begin tw_real=-16'sd23170;tw_imag=-16'sd23170;end
   default:begin tw_real=16'sd32767;tw_imag=16'sd0;end
  endcase
  if (tw_index == 0) begin
   product_real = {{2{br[DATA_WIDTH-1]}},br,15'b0};
   product_imag = {{2{bi[DATA_WIDTH-1]}},bi,15'b0};
  end
  else begin product_real=br*tw_real-bi*tw_imag;product_imag=br*tw_imag+bi*tw_real;end
  upper_real = half_scaled(ar_wide + (product_real >>> 15));
  upper_imag = half_scaled(ai_wide + (product_imag >>> 15));
  lower_real = half_scaled(ar_wide - (product_real >>> 15));
  lower_imag = half_scaled(ai_wide - (product_imag >>> 15));
 end
 assign in_ready=(state==COLLECT);
 assign out_valid=(state==OUTPUT);
 assign out_last=(state==OUTPUT && output_index==3'd7);
 assign out_real=mem_real[output_index];assign out_imag=mem_imag[output_index];
 always @(posedge clk or negedge rst_n) begin
  if(!rst_n)begin state<=COLLECT;input_count<=0;stage<=0;group_index<=0;j_index<=0;output_index<=0;for(addr=0;addr<8;addr=addr+1)begin mem_real[addr]<=0;mem_imag[addr]<=0;end end
  else case(state)
   COLLECT:if(in_valid&&in_ready)begin
    mem_real[bit_reverse3(input_count)]<=in_real;mem_imag[bit_reverse3(input_count)]<=in_imag;
    if(input_count==3'd7)begin input_count<=0;stage<=0;group_index<=0;j_index<=0;state<=CALCULATE;end
    else input_count<=input_count+1'b1;
   end
   CALCULATE:begin
    mem_real[index0]<=upper_real[DATA_WIDTH-1:0];mem_imag[index0]<=upper_imag[DATA_WIDTH-1:0];
    mem_real[index1]<=lower_real[DATA_WIDTH-1:0];mem_imag[index1]<=lower_imag[DATA_WIDTH-1:0];
    if(j_index + 3'd1 < half_span)j_index<=j_index+1'b1;
    else begin
     j_index<=0;
     if(group_index + 3'd1 < groups)group_index<=group_index+1'b1;
     else begin group_index<=0;if(stage==2)begin state<=OUTPUT;output_index<=0;end else stage<=stage+1'b1;end
    end
   end
   OUTPUT:if(out_valid&&out_ready)begin if(output_index==3'd7)begin state<=COLLECT;output_index<=0;end else output_index<=output_index+1'b1;end
   default:state<=COLLECT;
  endcase
 end
endmodule
