`timescale 1ns/1ps
module tb_aes128_stream;
 reg clk=0, rst_n=0, begin_block=0, in_valid=0, out_ready=1;
 reg [7:0] in_byte=0;
 wire in_ready, out_valid, busy, done;
 wire [7:0] out_byte;
 reg [127:0] key=128'h000102030405060708090a0b0c0d0e0f;
 reg [127:0] plaintext=128'h00112233445566778899aabbccddeeff;
 reg [127:0] expected=128'h69c4e0d86a7b0430d8cdb78070b4c55a;
 integer i;
 aesenc1312 dut(clk,rst_n,begin_block,in_valid,in_byte,in_ready,
            out_valid,out_byte,out_ready,busy,done);
 always #5 clk=~clk;
 task send_byte(input [7:0] value);
  begin
   @(negedge clk); in_byte=value; in_valid=1;
   @(posedge clk);
   if(!in_ready) $fatal(1,"AES stream input not ready");
  end
 endtask
 initial begin
  repeat(3) @(negedge clk); rst_n=1;
  @(negedge clk); begin_block=1;
  @(negedge clk); begin_block=0;
  for(i=0;i<16;i=i+1) send_byte(key[127-i*8 -:8]);
  for(i=0;i<16;i=i+1) send_byte(plaintext[127-i*8 -:8]);
  @(negedge clk); in_valid=0;
  for(i=0;i<16;i=i+1) begin
   @(negedge clk);
   while(!out_valid) @(negedge clk);
   if(out_byte !== expected[127-i*8 -:8])
    $fatal(1,"AES stream byte %0d got %02x expected %02x",i,out_byte,expected[127-i*8 -:8]);
  end
  wait(done); #1;
  if(busy || out_valid) $fatal(1,"AES stream did not return idle after output");
  @(posedge clk); #1;
  if(done) $fatal(1,"AES stream done was not a one-cycle pulse");
  $display("PASS: AES byte-stream wrapper loaded key/plaintext and emitted the FIPS-197 ciphertext");
  $finish;
 end
 initial begin #10000; $fatal(1,"timeout"); end
endmodule
