`timescale 1ns/1ps
module tb_apb_register_bank;
 reg PCLK=0,PRESETn=0,PSEL=0,PENABLE=0,PWRITE=0;reg[7:0]PADDR=0;reg[31:0]PWDATA=0;reg[3:0]PSTRB=0;
 wire[31:0]PRDATA,r0,r1,r2,r3;wire PREADY,PSLVERR;
 apbreg49162 dut(PCLK,PRESETn,PADDR,PSEL,PENABLE,PWRITE,PWDATA,PSTRB,PRDATA,PREADY,PSLVERR,r0,r1,r2,r3);
 always #5 PCLK=~PCLK;
 task access(input bit wr,input[7:0]addr,input[31:0]data,input[3:0]strb);begin
  @(negedge PCLK);PSEL=1;PENABLE=0;PWRITE=wr;PADDR=addr;PWDATA=data;PSTRB=strb;
  @(negedge PCLK);PENABLE=1;#1;
  if(!PREADY)$fatal(1,"PREADY low during access");
  @(posedge PCLK);#1;@(negedge PCLK);PSEL=0;PENABLE=0;PWRITE=0;
 end endtask
 initial begin
  repeat(2)@(negedge PCLK);PRESETn=1;
  access(1,8'h04,32'h12345678,4'hF);if(r1!==32'h12345678)$fatal(1,"write failed");
  access(1,8'h04,32'h0000AA00,4'b0010);if(r1!==32'h1234AA78)$fatal(1,"byte strobe failed: %h",r1);
  @(negedge PCLK);PSEL=1;PENABLE=1;PWRITE=0;PADDR=8'h04;#1;if(PRDATA!==32'h1234AA78||PSLVERR)$fatal(1,"readback failed");
  PADDR=8'h20;#1;if(!PSLVERR)$fatal(1,"invalid address was not flagged");
  $display("PASS: APB setup/access, byte strobes, readback, PREADY, invalid-address PSLVERR");$finish;
 end
 initial begin #100000;$fatal(1,"timeout");end
endmodule
