`timescale 1ns/1ps
// APB4-compatible four-word, 32-bit register bank.
module apbreg49162 (
 input wire PCLK,input wire PRESETn,input wire [7:0] PADDR,input wire PSEL,input wire PENABLE,
 input wire PWRITE,input wire [31:0] PWDATA,input wire [3:0] PSTRB,
 output reg [31:0] PRDATA,output wire PREADY,output reg PSLVERR,
 output reg [31:0] reg0,output reg [31:0] reg1,output reg [31:0] reg2,output reg [31:0] reg3
);
 wire access = PSEL & PENABLE;
 // Byte selection uses PSTRB. Decode the word containing the byte address.
 wire [7:0] word_addr = PADDR & 8'hFC;
 wire valid_addr = (word_addr[7:4] == 4'h0);
 assign PREADY = access;
 always @* begin
  PRDATA=32'h0; PSLVERR=0;
  if(access) begin
   if(!valid_addr) PSLVERR=1;
   else case(word_addr)
    8'h00:PRDATA=reg0;8'h04:PRDATA=reg1;8'h08:PRDATA=reg2;8'h0C:PRDATA=reg3;
    default: PRDATA=0;
   endcase
  end
 end
 always @(posedge PCLK or negedge PRESETn) begin
  if(!PRESETn) begin reg0<=0;reg1<=0;reg2<=0;reg3<=0;end
  else if(access && PWRITE && valid_addr) case(word_addr)
   8'h00:begin if(PSTRB[0])reg0[7:0]<=PWDATA[7:0];if(PSTRB[1])reg0[15:8]<=PWDATA[15:8];if(PSTRB[2])reg0[23:16]<=PWDATA[23:16];if(PSTRB[3])reg0[31:24]<=PWDATA[31:24];end
   8'h04:begin if(PSTRB[0])reg1[7:0]<=PWDATA[7:0];if(PSTRB[1])reg1[15:8]<=PWDATA[15:8];if(PSTRB[2])reg1[23:16]<=PWDATA[23:16];if(PSTRB[3])reg1[31:24]<=PWDATA[31:24];end
   8'h08:begin if(PSTRB[0])reg2[7:0]<=PWDATA[7:0];if(PSTRB[1])reg2[15:8]<=PWDATA[15:8];if(PSTRB[2])reg2[23:16]<=PWDATA[23:16];if(PSTRB[3])reg2[31:24]<=PWDATA[31:24];end
   8'h0C:begin if(PSTRB[0])reg3[7:0]<=PWDATA[7:0];if(PSTRB[1])reg3[15:8]<=PWDATA[15:8];if(PSTRB[2])reg3[23:16]<=PWDATA[23:16];if(PSTRB[3])reg3[31:24]<=PWDATA[31:24];end
   default: begin end
  endcase
 end
endmodule
