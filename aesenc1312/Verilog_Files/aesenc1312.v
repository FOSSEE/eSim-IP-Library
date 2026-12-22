`timescale 1ns/1ps
// Byte-stream wrapper for eSim and software-facing integration. Send
// begin_block, then 16 key bytes followed by 16 plaintext bytes, most
// significant byte first. Ciphertext is returned in the same byte order.
module aesenc1312 (
 input wire clk, input wire rst_n,
 input wire begin_block,
 input wire in_valid, input wire [7:0] in_byte, output wire in_ready,
 output wire out_valid, output wire [7:0] out_byte, input wire out_ready,
 output wire busy, output reg done
);
 localparam IDLE=2'd0, LOAD=2'd1, ENCRYPT=2'd2, OUTPUT=2'd3;
 reg [1:0] state_q;
 reg [4:0] byte_count_q;
 reg [127:0] key_q, plaintext_q, ciphertext_q;
 reg core_start_q;
 wire [127:0] core_ciphertext;
 wire unused_core_busy, core_done;
 reg out_valid_q;
 assign in_ready=(state_q==LOAD);
 assign out_valid=out_valid_q;
 assign out_byte=ciphertext_q[127:120];
 assign busy=(state_q!=IDLE);

 aes128_core core(
  .clk(clk),.rst_n(rst_n),.start(core_start_q),.key(key_q),
  .plaintext(plaintext_q),.ciphertext(core_ciphertext),
  .busy(unused_core_busy),.done(core_done)
 );

 always @(posedge clk or negedge rst_n) begin
  if(!rst_n) begin
   state_q<=IDLE; byte_count_q<=0; key_q<=0; plaintext_q<=0;
   ciphertext_q<=0; core_start_q<=0; out_valid_q<=0; done<=0;
  end else begin
   core_start_q<=0;
   done<=0;
   case(state_q)
    IDLE: if(begin_block) begin
     byte_count_q<=0; key_q<=0; plaintext_q<=0;
     out_valid_q<=0; state_q<=LOAD;
    end
    LOAD: if(in_valid) begin
     if(byte_count_q<16) key_q<={key_q[119:0],in_byte};
     else plaintext_q<={plaintext_q[119:0],in_byte};
     if(byte_count_q==31) begin
      core_start_q<=1; byte_count_q<=0; state_q<=ENCRYPT;
     end else byte_count_q<=byte_count_q+1'b1;
    end
    ENCRYPT: if(core_done) begin
     ciphertext_q<=core_ciphertext; out_valid_q<=1;
     byte_count_q<=0; state_q<=OUTPUT;
    end
    OUTPUT: if(out_valid_q&&out_ready) begin
     if(byte_count_q==15) begin
      out_valid_q<=0; done<=1; state_q<=IDLE;
     end else begin
      ciphertext_q<={ciphertext_q[119:0],8'h00};
      byte_count_q<=byte_count_q+1'b1;
     end
    end
    default: state_q<=IDLE;
   endcase
  end
 end
endmodule

// Iterative AES-128 block encryptor (ECB primitive; key expansion is internal).
// NgVeri imports a single file named for the top module.
/* verilator lint_off DECLFILENAME */
module aes128_core (
/* verilator lint_on DECLFILENAME */
 input wire clk,input wire rst_n,input wire start,input wire [127:0] key,input wire [127:0] plaintext,
 output reg [127:0] ciphertext,output reg busy,output reg done
);
 reg [127:0] state_q,key_q;reg [3:0] round_q;
 wire [127:0] sub_state=sub_bytes(state_q);
 wire [127:0] shifted_state=shift_rows(sub_state);
 wire [127:0] mixed_state=mix_columns(shifted_state);
 wire [127:0] next_round_key=expand_key(key_q,round_q);
 wire [127:0] round_state=(round_q==4'd10)?shifted_state:mixed_state;
 function [7:0] gf_mult;input [7:0]a;input [7:0]b;reg[7:0]aa,bb,p;integer i;begin aa=a;bb=b;p=0;for(i=0;i<8;i=i+1)begin if(bb[0])p=p^aa;if(aa[7])aa=(aa<<1)^8'h1B;else aa=aa<<1;bb=bb>>1;end gf_mult=p;end endfunction
 function [7:0] rotl8;input[7:0]x;input integer n;begin rotl8=(x<<n)|(x>>(8-n));end endfunction
 function [7:0] sbox;input[7:0]x;reg[7:0]x2,x4,x8,x16,x32,x64,x128,inv;begin
  x2=gf_mult(x,x);x4=gf_mult(x2,x2);x8=gf_mult(x4,x4);x16=gf_mult(x8,x8);x32=gf_mult(x16,x16);x64=gf_mult(x32,x32);x128=gf_mult(x64,x64);
  inv=gf_mult(gf_mult(gf_mult(gf_mult(gf_mult(gf_mult(x2,x4),x8),x16),x32),x64),x128);
  sbox=inv^rotl8(inv,1)^rotl8(inv,2)^rotl8(inv,3)^rotl8(inv,4)^8'h63;
 end endfunction
 function [31:0] subword;input[31:0]w;begin subword={sbox(w[31:24]),sbox(w[23:16]),sbox(w[15:8]),sbox(w[7:0])};end endfunction
 function [7:0] rcon;input[3:0]r;begin case(r)
  1:rcon=8'h01;2:rcon=8'h02;3:rcon=8'h04;4:rcon=8'h08;5:rcon=8'h10;6:rcon=8'h20;7:rcon=8'h40;8:rcon=8'h80;9:rcon=8'h1B;10:rcon=8'h36;default:rcon=0;endcase end endfunction
 function [127:0] sub_bytes;input[127:0]s;reg[127:0]t;integer i;begin for(i=0;i<16;i=i+1)t[127-i*8 -:8]=sbox(s[127-i*8 -:8]);sub_bytes=t;end endfunction
 function [127:0] shift_rows;input[127:0]s;reg[127:0]t;integer r,c,src;begin for(c=0;c<4;c=c+1)for(r=0;r<4;r=r+1)begin src=((c+r)%4)*4+r;t[127-(c*4+r)*8 -:8]=s[127-src*8 -:8];end shift_rows=t;end endfunction
 function [127:0] mix_columns;input[127:0]s;reg[127:0]t;reg[7:0]a0,a1,a2,a3;integer c;begin for(c=0;c<4;c=c+1)begin
  a0=s[127-c*32 -:8];a1=s[119-c*32 -:8];a2=s[111-c*32 -:8];a3=s[103-c*32 -:8];
  t[127-c*32 -:8]=gf_mult(a0,2)^gf_mult(a1,3)^a2^a3;
  t[119-c*32 -:8]=a0^gf_mult(a1,2)^gf_mult(a2,3)^a3;
  t[111-c*32 -:8]=a0^a1^gf_mult(a2,2)^gf_mult(a3,3);
  t[103-c*32 -:8]=gf_mult(a0,3)^a1^a2^gf_mult(a3,2);
 end mix_columns=t;end endfunction
 function [127:0] expand_key;input[127:0]k;input[3:0]r;reg[31:0]w0,w1,w2,w3,n0,n1,n2,n3,rot;begin
  w0=k[127:96];w1=k[95:64];w2=k[63:32];w3=k[31:0];rot={w3[23:0],w3[31:24]};
  n0=w0^subword(rot)^{rcon(r),24'h0};n1=w1^n0;n2=w2^n1;n3=w3^n2;expand_key={n0,n1,n2,n3};
 end endfunction
 always @(posedge clk or negedge rst_n)begin
  if(!rst_n)begin state_q<=0;key_q<=0;round_q<=0;ciphertext<=0;busy<=0;done<=0;end
  else begin done<=0;if(start&&!busy)begin state_q<=plaintext^key;key_q<=key;round_q<=1;busy<=1;end
   else if(busy)begin state_q<=round_state^next_round_key;key_q<=next_round_key;if(round_q==10)begin ciphertext<=round_state^next_round_key;busy<=0;done<=1;round_q<=0;end else round_q<=round_q+1'b1;end
  end
 end
endmodule
