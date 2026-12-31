`timescale 1ns/1ps
module tb_aes128;
 reg clk=0,rst_n=0,start=0;reg[127:0]key=0,plaintext=0;wire[127:0]ciphertext;wire busy,done;
 aes128_core dut(clk,rst_n,start,key,plaintext,ciphertext,busy,done);always #5 clk=~clk;
 initial begin repeat(3)@(negedge clk);rst_n=1;key=128'h000102030405060708090a0b0c0d0e0f;plaintext=128'h00112233445566778899aabbccddeeff;@(negedge clk);start=1;@(negedge clk);start=0;wait(done);#1;if(ciphertext!==128'h69c4e0d86a7b0430d8cdb78070b4c55a)$fatal(1,"AES FIPS-197 vector failed: %h",ciphertext);if(busy)$fatal(1,"AES busy not cleared");@(posedge clk);#1;if(done)$fatal(1,"AES done was not a one-cycle pulse");
  @(negedge clk);key=128'h00000000000000000000000000000000;plaintext=128'h00000000000000000000000000000000;start=1;@(negedge clk);start=0;wait(done);#1;if(ciphertext!==128'h66e94bd4ef8a2c3b884cfa59ca342b2e)$fatal(1,"AES zero-key known-answer vector failed: %h",ciphertext);
  $display("PASS: AES-128 FIPS-197 published and zero-key vectors; 10 rounds, busy/done behavior");$finish;end
 initial begin #1000000;$fatal(1,"timeout");end
endmodule
