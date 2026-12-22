`timescale 1ns/1ps
module tb_fft_core;
 reg clk=0,rst_n=0,in_valid=0,out_ready=0;reg signed[15:0]in_real=0,in_imag=0;
 wire in_ready,out_valid,out_last;wire signed[15:0]out_real,out_imag;
 fft_core dut(clk,rst_n,in_valid,in_ready,in_real,in_imag,out_valid,out_ready,out_real,out_imag,out_last);
 always #5 clk=~clk;
 integer n;reg signed[15:0] got_r[0:7],got_i[0:7];
 task send(input signed[15:0]r,input signed[15:0]i);begin @(negedge clk);while(!in_ready)@(negedge clk);in_real=r;in_imag=i;in_valid=1;@(negedge clk);in_valid=0;end endtask
 task collect;begin wait(out_valid);@(negedge clk);if(!out_valid)$fatal(1,"FFT valid disappeared");got_r[0]=out_real;got_i[0]=out_imag;out_ready=0;repeat(3)begin @(negedge clk);if(!out_valid||out_real!==got_r[0]||out_imag!==got_i[0]||out_last)$fatal(1,"FFT output not held stable during stall");end out_ready=1;
  n=0;while(n<8)begin @(posedge clk);if(out_valid&&out_ready)begin got_r[n]=out_real;got_i[n]=out_imag;if(out_last!==(n==7))$fatal(1,"FFT out_last mismatch at %0d",n);n=n+1;end end @(negedge clk);out_ready=0;end endtask
 task check_impulse;begin send(16'sd8000,0);for(n=1;n<8;n=n+1)send(0,0);collect();for(n=0;n<8;n=n+1)if(got_r[n]!==16'sd1000||got_i[n]!==0)$fatal(1,"impulse bin %0d: %0d+j%0d",n,got_r[n],got_i[n]);end endtask
 task check_dc;begin for(n=0;n<8;n=n+1)send(16'sd800,0);collect();if(got_r[0]!==16'sd800||got_i[0]!==0)$fatal(1,"DC bin0 wrong: %0d+j%0d",got_r[0],got_i[0]);for(n=1;n<8;n=n+1)if(got_r[n]!==0||got_i[n]!==0)$fatal(1,"DC leakage bin %0d: %0d+j%0d",n,got_r[n],got_i[n]);end endtask
 task check_tone;begin send(0,0);send(707,0);send(1000,0);send(707,0);send(0,0);send(-707,0);send(-1000,0);send(-707,0);collect();if(got_r[1] < -3||got_r[1] > 3||got_i[1] > -495||got_i[1] < -505)$fatal(1,"FFT tone bin1 wrong: %0d+j%0d",got_r[1],got_i[1]);if(got_r[7] < -3||got_r[7] > 3||got_i[7] < 495||got_i[7] > 505)$fatal(1,"FFT tone bin7 wrong: %0d+j%0d",got_r[7],got_i[7]);for(n=0;n<8;n=n+1)if(n!=1&&n!=7&&(got_r[n]>4||got_r[n]<-4||got_i[n]>4||got_i[n]<-4))$fatal(1,"FFT tone leaked into bin %0d: %0d+j%0d",n,got_r[n],got_i[n]);end endtask
 initial begin repeat(3)@(negedge clk);rst_n=1;check_impulse();check_dc();check_tone();$display("PASS: FFT impulse, DC and bin-1 tone; natural order, backpressure hold, out_last");$finish;end
 initial begin #100000;$fatal(1,"timeout");end
endmodule
