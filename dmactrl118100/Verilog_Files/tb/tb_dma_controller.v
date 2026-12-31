`timescale 1ns/1ps
module tb_dma_controller;
 reg clk=0,rst_n=0,start=0;reg[31:0]src_addr=0,dst_addr=0;reg[15:0]word_count=0;
 wire rd_valid,rd_ready,wr_valid,wr_ready,busy,done;wire[31:0]rd_addr,wr_addr,wr_data;
 reg pending=0,rd_data_valid=0;reg[31:0]rd_data=0;reg[31:0]pending_addr=0;integer delay_count=0,cycles=0;reg[31:0]mem[0:15];integer i;
 dma_controller dut(clk,rst_n,start,src_addr,dst_addr,word_count,rd_valid,rd_ready,rd_addr,rd_data,rd_data_valid,wr_valid,wr_ready,wr_addr,wr_data,busy,done);
 always #5 clk=~clk;
 assign rd_ready=!pending;assign wr_ready=(cycles%4!=0);
 always @(posedge clk)begin
  cycles<=cycles+1;rd_data_valid<=0;
  if(!rst_n)begin pending<=0;delay_count<=0;end
  else if(rd_valid&&rd_ready)begin pending<=1;pending_addr<=rd_addr;delay_count<=2;end
  else if(pending)begin if(delay_count==0)begin rd_data<=mem[pending_addr>>2];rd_data_valid<=1;pending<=0;end else delay_count<=delay_count-1;end
  if(wr_valid&&wr_ready)mem[wr_addr>>2]<=wr_data;
 end
 initial begin for(i=0;i<16;i=i+1)mem[i]=0;mem[0]=32'h01234567;mem[1]=32'h89ABCDEF;mem[2]=32'h55AA55AA;mem[3]=32'hDEADBEEF;
  repeat(3)@(negedge clk);rst_n=1;@(negedge clk);src_addr=0;dst_addr=16;word_count=4;start=1;@(negedge clk);start=0;
  wait(done);#1;if(busy)$fatal(1,"DMA busy after done");if(mem[4]!==32'h01234567||mem[5]!==32'h89ABCDEF||mem[6]!==32'h55AA55AA||mem[7]!==32'hDEADBEEF)$fatal(1,"DMA memory copy failed: %h %h %h %h",mem[4],mem[5],mem[6],mem[7]);
  @(negedge clk);word_count=0;start=1;@(negedge clk);start=0;wait(done);$display("PASS: DMA four-word memory copy with delayed reads, write stalls, address stepping, busy/done, zero-length transfer");$finish;
 end
 initial begin #100000;$fatal(1,"timeout");end
endmodule
