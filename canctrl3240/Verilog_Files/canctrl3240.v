`timescale 1ns/1ps
// Compact eSim demonstration adapter: one standard CAN data frame carrying
// two bytes. The complete CAN 2.0A/B controller below remains the reusable
// 29-bit-ID, 0-to-8-byte core verified by the RTL testbench.
module canctrl3240 (
 input wire clk,input wire rst_n,input wire bit_tick,input wire tx_valid,
 output wire tx_ready,input wire [10:0] tx_id,input wire [15:0] tx_data,
 input wire can_rx,output wire can_tx,output wire tx_done,output wire tx_ack_error,
 output wire tx_arbitration_lost,output wire tx_error,output wire rx_valid,
 output wire [10:0] rx_id,output wire [3:0] rx_dlc,output wire [15:0] rx_data,
 output wire rx_error,output wire tx_busy
);
 // The compact interface exports the 11-bit identifier and two data bytes.
 wire [17:0] unused_id_hi;
 wire [47:0] unused_data_hi;
 wire unused_ide,unused_rtr;
 can2_controller_impl core(
  .clk(clk),.rst_n(rst_n),.bit_tick(bit_tick),.tx_valid(tx_valid),.tx_ready(tx_ready),
  .tx_id({18'd0,tx_id}),.tx_ide(1'b0),.tx_rtr(1'b0),.tx_dlc(4'd2),
  .tx_data({48'd0,tx_data}),.can_rx(can_rx),.can_tx(can_tx),
  .tx_done(tx_done),.tx_ack_error(tx_ack_error),
  .tx_arbitration_lost(tx_arbitration_lost),.tx_error(tx_error),.rx_valid(rx_valid),
  .rx_id({unused_id_hi,rx_id}),.rx_ide(unused_ide),.rx_rtr(unused_rtr),.rx_dlc(rx_dlc),.rx_data({unused_data_hi,rx_data}),
  .rx_error(rx_error),.tx_busy(tx_busy)
 );
endmodule

// Classical CAN 2.0A/B frame controller. `bit_tick` is supplied by a bit-timing
// unit; one tick is one CAN bit/sample point. Supports standard/extended data
// and remote frames, CRC-15, bit stuffing, ACK, arbitration loss and RX checks.
// NgVeri imports a single file named for the top module.
/* verilator lint_off DECLFILENAME */
module can2_controller_impl (
/* verilator lint_on DECLFILENAME */
 input wire clk,input wire rst_n,input wire bit_tick,input wire tx_valid,output wire tx_ready,
 input wire [28:0] tx_id,input wire tx_ide,input wire tx_rtr,input wire [3:0] tx_dlc,input wire [63:0] tx_data,
 input wire can_rx,output wire can_tx,
 output reg tx_done,output reg tx_ack_error,output reg tx_arbitration_lost,output reg tx_error,
 output reg rx_valid,output reg [28:0] rx_id,output reg rx_ide,output reg rx_rtr,output reg [3:0] rx_dlc,output reg [63:0] rx_data,output reg rx_error,output wire tx_busy
);
 reg tx_busy_q,tx_drive,tx_ide_q,tx_rtr_q;reg [28:0]tx_id_q;reg[3:0]tx_dlc_q;reg[63:0]tx_data_q;
 reg[7:0]tx_index;reg[2:0]tx_run;reg tx_last,tx_current_stuff;reg[14:0]tx_crc_q;reg tx_raw_current;
 wire[7:0]tx_data_start=tx_ide_q?8'd39:8'd19;
 wire[7:0]tx_payload_bits=tx_rtr_q?8'd0:(tx_dlc_q*8);
 wire[7:0]tx_crc_start=tx_data_start+tx_payload_bits;
 wire[7:0]tx_crc_end=tx_crc_start+8'd14;
 wire[7:0]tx_ack_index=tx_crc_end+8'd2;
 wire[7:0]tx_end_index=tx_crc_end+8'd13;
 wire[7:0]tx_arb_end=tx_ide_q?8'd32:8'd12;
 reg [7:0]tx_next_index;reg[14:0]tx_crc_after;reg tx_next_raw;reg[2:0]tx_next_run;reg tx_next_last;
 reg rx_active,rx_last;reg[2:0]rx_run;reg[7:0]rx_count;reg[10:0]rx_base_id;reg[17:0]rx_ext_id;reg rx_ide_q,rx_rtr_q;reg[3:0]rx_dlc_q;reg[63:0]rx_data_q;reg[14:0]rx_crc_calc;reg[13:0]rx_crc_shift;reg rx_crc_ok,rx_format_error;
 wire[7:0]rx_data_start=rx_ide_q?8'd39:8'd19;
 wire[7:0]rx_payload_bits=rx_rtr_q?8'd0:(rx_dlc_q*8);
 wire[7:0]rx_crc_input_end=rx_data_start+rx_payload_bits-1'b1;
 wire[7:0]rx_crc_end=rx_crc_input_end+8'd15;
 wire[7:0]rx_ack_index=rx_crc_end+8'd2;
 wire[7:0]rx_eof_end=rx_crc_end+8'd10;
 wire ack_drive=rx_active&&!tx_busy_q&&rx_crc_ok&&!rx_format_error&&(rx_count==rx_ack_index);
 assign can_tx=tx_busy_q?tx_drive:(ack_drive?1'b0:1'b1);
 assign tx_busy=tx_busy_q;assign tx_ready=!tx_busy_q&&!rx_active;
 function[14:0]crc15_next;input[14:0]c;input bit_in;reg feedback;begin feedback=c[14]^bit_in;crc15_next={c[13:0],1'b0};if(feedback)crc15_next=crc15_next^15'h4599;end endfunction
 function raw_bit_fn;input[7:0]idx;input[14:0]crc_value;input[28:0]id_value;input ide_value;input rtr_value;input[3:0]dlc_value;input[63:0]data_value;input[7:0]data_start;input[7:0]crc_start;integer p;begin
  raw_bit_fn=1'b1;
  if(idx==0)raw_bit_fn=1'b0;
  else if(idx<=11)begin p={24'd0,idx}-1;if(ide_value)raw_bit_fn=id_value[28-p];else raw_bit_fn=id_value[10-p];end
  else if(ide_value)begin
   if(idx==12||idx==13)raw_bit_fn=1'b1;
   else if(idx>=14&&idx<=31)raw_bit_fn=id_value[31-idx];
   else if(idx==32)raw_bit_fn=rtr_value;
   else if(idx==33||idx==34)raw_bit_fn=1'b0;
   else if(idx>=35&&idx<=38)raw_bit_fn=dlc_value[38-idx];
  end else begin
   if(idx==12)raw_bit_fn=rtr_value;
   else if(idx==13||idx==14)raw_bit_fn=1'b0;
   else if(idx>=15&&idx<=18)raw_bit_fn=dlc_value[18-idx];
  end
  if(idx>=data_start&&idx<crc_start)begin p={24'd0,idx}-{24'd0,data_start};raw_bit_fn=data_value[(p/8)*8+(7-(p%8))];end
  else if(idx>=crc_start&&idx<crc_start+15)raw_bit_fn=crc_value[14-(idx-crc_start)];
 end endfunction
 always @* begin
  tx_next_index=tx_index+1'b1;tx_crc_after=tx_crc_q;tx_next_raw=1'b1;tx_next_run=0;tx_next_last=tx_last;
  if(tx_index<tx_crc_start)tx_crc_after=crc15_next(tx_crc_q,tx_raw_current);
  tx_next_raw=raw_bit_fn(tx_next_index,tx_crc_after,tx_id_q,tx_ide_q,tx_rtr_q,tx_dlc_q,tx_data_q,tx_data_start,tx_crc_start);
  if(tx_index<=tx_crc_end)begin
   if(tx_run==0||tx_raw_current!=tx_last)begin tx_next_run=1;tx_next_last=tx_raw_current;end
   else begin tx_next_run=tx_run+1'b1;tx_next_last=tx_last;end
  end
 end
 always @(posedge clk or negedge rst_n)begin
  if(!rst_n)begin tx_busy_q<=0;tx_drive<=1;tx_ide_q<=0;tx_rtr_q<=0;tx_id_q<=0;tx_dlc_q<=0;tx_data_q<=0;tx_index<=0;tx_run<=0;tx_last<=1;tx_current_stuff<=0;tx_crc_q<=0;tx_raw_current<=0;tx_done<=0;tx_ack_error<=0;tx_arbitration_lost<=0;tx_error<=0;rx_active<=0;rx_last<=1;rx_run<=0;rx_count<=0;rx_base_id<=0;rx_ext_id<=0;rx_ide_q<=0;rx_rtr_q<=0;rx_dlc_q<=0;rx_data_q<=0;rx_crc_calc<=0;rx_crc_shift<=0;rx_crc_ok<=0;rx_format_error<=0;rx_valid<=0;rx_id<=0;rx_ide<=0;rx_rtr<=0;rx_dlc<=0;rx_data<=0;rx_error<=0;end
  else begin
   tx_done<=0;tx_ack_error<=0;tx_arbitration_lost<=0;tx_error<=0;rx_valid<=0;rx_error<=0;
   if(tx_valid&&tx_ready)begin
    if(tx_dlc>8)tx_error<=1;
    else begin tx_id_q<=tx_id;tx_ide_q<=tx_ide;tx_rtr_q<=tx_rtr;tx_dlc_q<=tx_dlc;tx_data_q<=tx_data;tx_crc_q<=0;tx_index<=0;tx_run<=0;tx_last<=1;tx_current_stuff<=0;tx_raw_current<=0;tx_drive<=0;tx_busy_q<=1;end
   end
   if(tx_busy_q&&bit_tick)begin
    if(!tx_current_stuff&&tx_index<=tx_arb_end&&tx_raw_current&&!can_rx)begin tx_busy_q<=0;tx_drive<=1;tx_arbitration_lost<=1;end
    else begin
     if(!tx_current_stuff&&tx_index==tx_ack_index&&can_rx)tx_ack_error<=1;
     if(tx_current_stuff)begin
      tx_current_stuff<=0;tx_raw_current<=raw_bit_fn(tx_index,tx_crc_q,tx_id_q,tx_ide_q,tx_rtr_q,tx_dlc_q,tx_data_q,tx_data_start,tx_crc_start);tx_drive<=raw_bit_fn(tx_index,tx_crc_q,tx_id_q,tx_ide_q,tx_rtr_q,tx_dlc_q,tx_data_q,tx_data_start,tx_crc_start);
     end else if(tx_index==tx_end_index)begin tx_busy_q<=0;tx_drive<=1;tx_done<=1;end
     else begin
      tx_index<=tx_next_index;tx_raw_current<=tx_next_raw;
      if(tx_index<tx_crc_start)tx_crc_q<=tx_crc_after;
      if(tx_index<=tx_crc_end&&tx_next_run==5)begin tx_drive<=~tx_raw_current;tx_current_stuff<=1;tx_run<=1;tx_last<=~tx_raw_current;end
      else begin tx_drive<=tx_next_raw;tx_current_stuff<=0;tx_run<=tx_next_run;tx_last<=tx_next_last;end
     end
    end
   end
   if(bit_tick&&!tx_busy_q&&!rx_active&&can_rx==1'b0)begin
    rx_active<=1;rx_count<=1;rx_base_id<=0;rx_ext_id<=0;rx_ide_q<=0;rx_rtr_q<=0;rx_dlc_q<=0;rx_data_q<=0;rx_crc_calc<=crc15_next(15'd0,1'b0);rx_crc_shift<=0;rx_crc_ok<=0;rx_format_error<=0;rx_run<=1;rx_last<=0;
   end else if(bit_tick&&rx_active)begin
    // A final stuff bit can follow the last CRC bit before the CRC delimiter.
    // Consume it too; otherwise RX counts it as the delimiter and the ACK
    // position shifts by one on frames with a run of five CRC bits.
    if(rx_run==5&&rx_count<=rx_crc_end+8'd1)begin
     if(can_rx==rx_last)begin rx_format_error<=1;rx_active<=0;rx_error<=1;end else begin rx_run<=1;rx_last<=can_rx;end
    end else begin
     if(rx_count<=rx_crc_input_end)rx_crc_calc<=crc15_next(rx_crc_calc,can_rx);
     if(rx_count>rx_crc_input_end&&rx_count<=rx_crc_end)rx_crc_shift<={rx_crc_shift[12:0],can_rx};
     if(rx_count<=rx_crc_end)begin if(rx_run==0||can_rx!=rx_last)rx_run<=1;else rx_run<=rx_run+1'b1;rx_last<=can_rx;end
     if(rx_count>=1&&rx_count<=11)rx_base_id<={rx_base_id[9:0],can_rx};
     if(rx_count==12&&!rx_ide_q)rx_rtr_q<=can_rx;
     if(rx_count==13)rx_ide_q<=can_rx;
     if(rx_ide_q&&rx_count==32)rx_rtr_q<=can_rx;
     if(rx_ide_q&&rx_count>=14&&rx_count<=31)rx_ext_id<={rx_ext_id[16:0],can_rx};
     if((!rx_ide_q&&rx_count>=15&&rx_count<=18)||(rx_ide_q&&rx_count>=35&&rx_count<=38))rx_dlc_q<={rx_dlc_q[2:0],can_rx};
     if(rx_count>=rx_data_start&&rx_count<rx_data_start+rx_payload_bits)rx_data_q<={rx_data_q[62:0],can_rx};
     if(rx_count==rx_crc_end)rx_crc_ok<=({rx_crc_shift[13:0],can_rx}==rx_crc_calc);
     if(rx_count==rx_crc_end+1&&can_rx!=1'b1)rx_format_error<=1;
     if(rx_count==rx_crc_end+3&&can_rx!=1'b1)rx_format_error<=1;
     if(rx_count>=rx_crc_end+4&&rx_count<=rx_eof_end&&can_rx!=1'b1)rx_format_error<=1;
     if(rx_count==rx_eof_end)begin rx_active<=0;if(rx_crc_ok&&!rx_format_error&&can_rx&&rx_dlc_q<=8)begin rx_valid<=1;rx_id<=rx_ide_q?{rx_base_id,rx_ext_id}:{18'd0,rx_base_id};rx_ide<=rx_ide_q;rx_rtr<=rx_rtr_q;rx_dlc<=rx_dlc_q;rx_data<=rx_data_q;end else rx_error<=1;end
     else rx_count<=rx_count+1'b1;
    end
   end
  end
 end
endmodule
