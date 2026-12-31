`timescale 1ns/1ps
module tb_uart_rx;
 reg clk=0,rst_n=0,rx=1;wire[7:0]data_out;wire data_valid,framing_error,busy;
 uartrx311 #(.CLKS_PER_BIT(16)) dut(clk,rst_n,rx,data_out,data_valid,framing_error,busy);
 always #5 clk=~clk;
 task bit_time(input bit v);begin rx=v;repeat(16)@(posedge clk);#1;end endtask
 task send_byte(input[7:0]v,input bit good_stop);integer b;begin bit_time(0);for(b=0;b<8;b=b+1)bit_time(v[b]);bit_time(good_stop);bit_time(1);end endtask
 integer valid_count=0,error_count=0;
 always @(posedge clk)begin if(data_valid)valid_count<=valid_count+1;if(framing_error)error_count<=error_count+1;end
 initial begin repeat(3)@(negedge clk);rst_n=1;repeat(4)@(negedge clk);send_byte(8'hA6,1);if(data_out!==8'hA6||valid_count!=1||error_count!=0)$fatal(1,"UART good frame failed: %h v=%0d e=%0d",data_out,valid_count,error_count);send_byte(8'h3C,0);if(data_out!==8'h3C||valid_count!=1||error_count!=1)$fatal(1,"UART framing error failed");$display("PASS: UART RX 8-N-1, LSB-first data, valid pulse, framing-error detection");$finish;end
 initial begin #100000;$fatal(1,"timeout");end
endmodule
