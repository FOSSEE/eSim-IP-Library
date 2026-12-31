`timescale 1ns/1ps
module dmactrl118100 (
 input wire clk,input wire rst_n,input wire start,input wire [31:0] src_addr,
 input wire [31:0] dst_addr,input wire [15:0] word_count,output wire rd_valid,
 input wire rd_ready,output wire [31:0] rd_addr,input wire [31:0] rd_data,
 input wire rd_data_valid,output wire wr_valid,input wire wr_ready,
 output wire [31:0] wr_addr,output wire [31:0] wr_data,output wire busy,output wire done
);
 dma_controller_impl #(.ADDR_WIDTH(32),.DATA_WIDTH(32),.COUNT_WIDTH(16)) core(.clk(clk),.rst_n(rst_n),.start(start),.src_addr(src_addr),.dst_addr(dst_addr),.word_count(word_count),.rd_valid(rd_valid),.rd_ready(rd_ready),.rd_addr(rd_addr),.rd_data(rd_data),.rd_data_valid(rd_data_valid),.wr_valid(wr_valid),.wr_ready(wr_ready),.wr_addr(wr_addr),.wr_data(wr_data),.busy(busy),.done(done));
endmodule

// Single-channel word DMA. One outstanding read; advances addresses by DATA_WIDTH/8 bytes.
// NgVeri imports a single file named for the top module.
/* verilator lint_off DECLFILENAME */
module dma_controller_impl #(parameter integer ADDR_WIDTH=32,DATA_WIDTH=32,COUNT_WIDTH=16) (
/* verilator lint_on DECLFILENAME */
 input wire clk,input wire rst_n,input wire start,input wire [ADDR_WIDTH-1:0] src_addr,input wire [ADDR_WIDTH-1:0] dst_addr,input wire [COUNT_WIDTH-1:0] word_count,
 output wire rd_valid,input wire rd_ready,output wire [ADDR_WIDTH-1:0] rd_addr,input wire [DATA_WIDTH-1:0] rd_data,input wire rd_data_valid,
 output wire wr_valid,input wire wr_ready,output wire [ADDR_WIDTH-1:0] wr_addr,output wire [DATA_WIDTH-1:0] wr_data,
 output wire busy,output reg done
);
 localparam IDLE=2'd0,READ_REQ=2'd1,READ_WAIT=2'd2,WRITE_REQ=2'd3;
 localparam integer BYTE_STEP=DATA_WIDTH/8;
 reg [1:0] state;reg [ADDR_WIDTH-1:0] src_q,dst_q;reg [COUNT_WIDTH-1:0] remaining;reg [DATA_WIDTH-1:0] data_q;
 assign rd_valid=(state==READ_REQ);assign rd_addr=src_q;assign wr_valid=(state==WRITE_REQ);assign wr_addr=dst_q;assign wr_data=data_q;assign busy=(state!=IDLE);
 always @(posedge clk or negedge rst_n) begin
  if(!rst_n)begin state<=IDLE;src_q<=0;dst_q<=0;remaining<=0;data_q<=0;done<=0;end
  else begin
   done<=0;
   case(state)
    IDLE:if(start)begin if(word_count==0)done<=1;else begin src_q<=src_addr;dst_q<=dst_addr;remaining<=word_count;state<=READ_REQ;end end
    READ_REQ: if (rd_valid && rd_ready) begin
     // A memory may return its data on the request handshake itself.
     if (rd_data_valid) begin
      data_q <= rd_data;
      state <= WRITE_REQ;
     end else state <= READ_WAIT;
    end
    READ_WAIT:if(rd_data_valid)begin data_q<=rd_data;state<=WRITE_REQ;end
    WRITE_REQ:if(wr_valid&&wr_ready)begin
     if(remaining==1)begin remaining<=0;state<=IDLE;done<=1;end
     else begin remaining<=remaining-1'b1;src_q<=src_q+BYTE_STEP;dst_q<=dst_q+BYTE_STEP;state<=READ_REQ;end
    end
    default:state<=IDLE;
   endcase
  end
 end
endmodule
