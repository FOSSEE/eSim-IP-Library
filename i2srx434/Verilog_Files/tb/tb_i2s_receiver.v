`timescale 1ns/1ps
module tb_i2s_receiver;
 reg bclk=0,rst_n=0,ws=0,sd=0;wire signed[15:0]left_sample,right_sample;wire left_valid,right_valid;
 i2s_receiver #(.WIDTH(16)) dut(bclk,rst_n,ws,sd,left_sample,right_sample,left_valid,right_valid);
 always #5 bclk=~bclk;
 task send_channel(input bit channel,input[15:0]sample);integer b;begin
  @(negedge bclk);ws=channel;sd=0;@(posedge bclk); // I2S one-bit delay after WS edge
  for(b=15;b>=0;b=b-1)begin @(negedge bclk);sd=sample[b];@(posedge bclk);end
 end endtask
 integer lv=0,rv=0;
 always @(posedge bclk)begin if(left_valid)lv<=lv+1;if(right_valid)rv<=rv+1;end
 initial begin ws=1;repeat(3)@(negedge bclk);rst_n=1;@(posedge bclk);send_channel(0,16'hA55A);#1;if(left_sample!==16'hA55A||!left_valid)$fatal(1,"left I2S failed %h",left_sample);send_channel(1,16'h3CC3);#1;if(right_sample!==16'h3CC3||!right_valid)$fatal(1,"right I2S failed %h",right_sample);$display("PASS: I2S one-bit WS delay, 16-bit left/right samples, per-channel valid pulses");$finish;end
 initial begin #100000;$fatal(1,"timeout");end
endmodule
