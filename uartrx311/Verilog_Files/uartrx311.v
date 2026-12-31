`timescale 1ns/1ps
// Asynchronous 8-N-1 UART receiver. CLKS_PER_BIT is the system-clock bit period.
module uartrx311 #(parameter integer CLKS_PER_BIT=16) (
 input wire clk,input wire rst_n,input wire rx,
 output reg [7:0] data_out,output reg data_valid,output reg framing_error,output reg busy
);
 localparam IDLE=2'd0, START=2'd1, DATA=2'd2, STOP=2'd3;
 reg [1:0] state;reg rx_meta,rx_sync;reg [31:0] count;reg [2:0] bit_idx;reg [7:0] shift;
 always @(posedge clk or negedge rst_n) begin
  if(!rst_n)begin rx_meta<=1;rx_sync<=1;state<=IDLE;count<=0;bit_idx<=0;shift<=0;data_out<=0;data_valid<=0;framing_error<=0;busy<=0;end
  else begin
   rx_meta<=rx;rx_sync<=rx_meta;data_valid<=0;framing_error<=0;
   case(state)
    IDLE:begin busy<=0;count<=0;if(!rx_sync)begin state<=START;count<=CLKS_PER_BIT/2-1;busy<=1;end end
    START:if(count==0)begin if(!rx_sync)begin state<=DATA;count<=CLKS_PER_BIT-1;bit_idx<=0;end else begin state<=IDLE;busy<=0;end end else count<=count-1;
    DATA:if(count==0)begin shift[bit_idx]<=rx_sync;count<=CLKS_PER_BIT-1;if(bit_idx==7)state<=STOP;else bit_idx<=bit_idx+1'b1;end else count<=count-1;
    STOP:if(count==0)begin data_out<=shift;if(rx_sync)data_valid<=1;else framing_error<=1;state<=IDLE;busy<=0;count<=0;end else count<=count-1;
    default:begin state<=IDLE;busy<=0;end
   endcase
  end
 end
endmodule
