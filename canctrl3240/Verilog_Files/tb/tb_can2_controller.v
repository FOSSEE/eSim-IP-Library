`timescale 1ns/1ps
module tb_can2_controller;
 reg clk=0,rst_n=0,bit_tick=1;reg tx_valid_a=0;reg[28:0]tx_id_a=0;reg tx_ide_a=0,tx_rtr_a=0;reg[3:0]tx_dlc_a=0;reg[63:0]tx_data_a=0;
 wire ready_a,can_a,done_a,ackerr_a,arb_a,txerr_a,busy_a;wire rxvalid_b,rxerr_b,can_b;wire[28:0]rxid_b;wire rxide_b,rxrtr_b;wire[3:0]rxdcl_b;wire[63:0]rxdata_b;wire can_bus=can_a&can_b;
 can2_controller a(.clk(clk),.rst_n(rst_n),.bit_tick(bit_tick),.tx_valid(tx_valid_a),.tx_ready(ready_a),.tx_id(tx_id_a),.tx_ide(tx_ide_a),.tx_rtr(tx_rtr_a),.tx_dlc(tx_dlc_a),.tx_data(tx_data_a),.can_rx(can_bus),.can_tx(can_a),.tx_done(done_a),.tx_ack_error(ackerr_a),.tx_arbitration_lost(arb_a),.tx_error(txerr_a),.rx_valid(),.rx_id(),.rx_ide(),.rx_rtr(),.rx_dlc(),.rx_data(),.rx_error(),.tx_busy(busy_a));
 can2_controller b(.clk(clk),.rst_n(rst_n),.bit_tick(bit_tick),.tx_valid(1'b0),.tx_ready(),.tx_id(29'd0),.tx_ide(1'b0),.tx_rtr(1'b0),.tx_dlc(4'd0),.tx_data(64'd0),.can_rx(can_bus),.can_tx(can_b),.tx_done(),.tx_ack_error(),.tx_arbitration_lost(),.tx_error(),.rx_valid(rxvalid_b),.rx_id(rxid_b),.rx_ide(rxide_b),.rx_rtr(rxrtr_b),.rx_dlc(rxdcl_b),.rx_data(rxdata_b),.rx_error(rxerr_b),.tx_busy());
 always #5 clk=~clk;
 integer rx_count=0,stuff_count=0;reg [1:0] seen=0;reg ack_seen=0,arb_seen=0,txerr_seen=0;
 always @(posedge clk)begin if(done_a)seen[0]<=1;if(rxvalid_b)begin seen[1]<=1;rx_count<=rx_count+1;end if(ackerr_a)ack_seen<=1;if(arb_a)arb_seen<=1;if(txerr_a)txerr_seen<=1;if(bit_tick&&a.tx_busy_q&&a.tx_current_stuff)stuff_count<=stuff_count+1;end
 task launch(input[28:0]id,input bit ide,input bit rtr,input[3:0]dlc,input[63:0]data);begin @(negedge clk);tx_id_a=id;tx_ide_a=ide;tx_rtr_a=rtr;tx_dlc_a=dlc;tx_data_a=data;tx_valid_a=1;@(negedge clk);tx_valid_a=0;end endtask
 initial begin repeat(3)@(negedge clk);rst_n=1;seen=0;ack_seen=0;arb_seen=0;txerr_seen=0;launch(29'h321,0,0,2,64'h0000000000005AA5);wait(seen==2'b11);#1;if(ack_seen||arb_seen||txerr_seen)$fatal(1,"standard CAN transmit error");if(rxid_b!==29'h321||rxide_b!==0||rxrtr_b!==0||rxdcl_b!==2||rxdata_b[15:0]!==16'hA55A)$fatal(1,"standard CAN RX mismatch: id=%h ide=%b dlc=%d data=%h",rxid_b,rxide_b,rxdcl_b,rxdata_b);if(stuff_count==0)$fatal(1,"CAN test frame did not exercise stuffing");
  @(negedge clk);seen=0;ack_seen=0;arb_seen=0;txerr_seen=0;launch(29'h321,0,0,1,64'h00000000000000A5);wait(seen==2'b11);#1;if(ack_seen||arb_seen||txerr_seen)$fatal(1,"single-byte standard CAN transmit error");if(rxid_b!==29'h321||rxide_b!==0||rxdcl_b!==1||rxdata_b[7:0]!==8'hA5)$fatal(1,"single-byte standard CAN RX mismatch: id=%h dlc=%d data=%h",rxid_b,rxdcl_b,rxdata_b);
  @(negedge clk);seen=0;ack_seen=0;arb_seen=0;txerr_seen=0;launch(29'h1ABCDE,1,0,1,64'h00000000000000C3);wait(seen==2'b11);#1;if(ack_seen||arb_seen||txerr_seen)$fatal(1,"extended CAN transmit error");if(rxid_b!==29'h1ABCDE||rxide_b!==1||rxdcl_b!==1||rxdata_b[7:0]!==8'hC3)$fatal(1,"extended CAN RX mismatch: id=%h ide=%b dlc=%d data=%h",rxid_b,rxide_b,rxdcl_b,rxdata_b);
  $display("PASS: CAN 2.0 standard/extended 1/2-byte data frames, CRC-15, bit stuffing, receiver validation, ACK, frame payload");$finish;
 end
 initial begin #200000;$fatal(1,"timeout");end
endmodule
