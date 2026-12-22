`timescale 1ns/1ps
module tb_crc16_ccitt;
 reg clk=0,rst_n=0,start=0,data_valid=0,check=0; reg [7:0] data_in=0; reg [15:0] expected_crc=0;
 wire [15:0] crc; wire busy,done,match;
 crc2919 dut(clk,rst_n,start,data_valid,data_in,check,expected_crc,crc,busy,done,match);
 always #5 clk=~clk;
 task pulse_start; begin @(negedge clk);start=1;@(negedge clk);start=0;end endtask
 task put(input [7:0] b); begin @(negedge clk);data_in=b;data_valid=1;@(negedge clk);data_valid=0;end endtask
 integer i; reg [7:0] msg[0:8];
 initial begin
  msg[0]="1";msg[1]="2";msg[2]="3";msg[3]="4";msg[4]="5";msg[5]="6";msg[6]="7";msg[7]="8";msg[8]="9";
  repeat(3) @(negedge clk);rst_n=1;pulse_start();for(i=0;i<9;i=i+1)put(msg[i]);
  @(negedge clk);expected_crc=16'h29B1;check=1;@(negedge clk);check=0;wait(done);
  if(crc!==16'h29B1 || !match || busy) $fatal(1,"CRC standard vector failed: %h",crc);
  pulse_start();put("x");@(negedge clk);expected_crc=16'h0000;check=1;@(negedge clk);check=0;wait(done);
  if(match) $fatal(1,"CRC mismatch was not reported");
  $display("PASS: CRC-16/CCITT-FALSE 123456789=29B1; match and mismatch checks passed");$finish;
 end
 initial begin #100000;$fatal(1,"timeout");end
endmodule
