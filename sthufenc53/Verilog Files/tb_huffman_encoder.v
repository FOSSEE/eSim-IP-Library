// =============================================================================
// Module  : tb_huffman_encoder
// Project : Static Huffman Encoder Core - Testbench
// Author  : FOSSEE Internship
// Date    : 2026-11-04
//
// TC1  - Single A (00, 2 bits)        -> flush: 0x00
// TC2  - Single H (11111, 5 bits)     -> flush: 0xF8
// TC3  - AB (4 bits)                  -> flush: 0x10
// TC4  - ABCDE (13 bits)              -> 0x19, 0x70
// TC5  - 0xFF unknown                 -> no output (NOP)
// TC6  - ABCDEFGH (27 bits)           -> 0x19, 0x77, 0x7B, 0xE0
// TC7  - A x8 (16 bits)               -> 0x00, 0x00
// TC8  - H x3 (15 bits)               -> 0xFF, 0xF8
// =============================================================================

`timescale 1ns/1ps

module tb_huffman_encoder;

    reg        clk;
    reg        rst_n;
    reg        in_valid;
    reg        in_last;
    reg  [7:0] in_symbol;
    wire [7:0] out_byte;
    wire       out_valid;
    wire       busy;

    huffman_encoder uut (
        .clk       (clk),
        .rst_n     (rst_n),
        .in_valid  (in_valid),
        .in_last   (in_last),
        .in_symbol (in_symbol),
        .out_byte  (out_byte),
        .out_valid (out_valid),
        .busy      (busy)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    integer byte_count;
    initial byte_count = 0;

    always @(posedge clk) begin
        if (out_valid) begin
            byte_count = byte_count + 1;
            $display("[OUT] t=%0t ns  byte[%0d] = %b  (0x%02h)",
                     $time, byte_count, out_byte, out_byte);
        end
    end

    task send_symbol;
        input [7:0] sym;
        input       is_last;
        begin
            @(negedge clk);
            in_valid  = 1'b1;
            in_symbol = sym;
            in_last   = is_last;
            @(posedge clk);
            #1;
            in_valid  = 1'b0;
            in_last   = 1'b0;
            in_symbol = 8'h00;
        end
    endtask

    task wait_idle;
        begin
            repeat(10) @(posedge clk);
        end
    endtask

    task do_reset;
        begin
            @(negedge clk);
            rst_n     = 1'b0;
            in_valid  = 1'b0;
            in_last   = 1'b0;
            in_symbol = 8'h00;
            @(posedge clk); #1;
            @(posedge clk); #1;
            rst_n      = 1'b1;
            byte_count = 0;
        end
    endtask

    initial begin
        rst_n      = 1'b0;
        in_valid   = 1'b0;
        in_last    = 1'b0;
        in_symbol  = 8'h00;
        byte_count = 0;
        @(posedge clk); #1;
        @(posedge clk); #1;
        rst_n = 1'b1;
        @(posedge clk); #1;

        $display("\n=== TC1: A -> expect 0x00 ===");
        send_symbol(8'h41, 1'b1);
        wait_idle;

        $display("\n=== TC2: H -> expect 0xF8 ===");
        do_reset;
        send_symbol(8'h48, 1'b1);
        wait_idle;

        $display("\n=== TC3: AB -> expect 0x10 ===");
        do_reset;
        send_symbol(8'h41, 1'b0);
        send_symbol(8'h42, 1'b1);
        wait_idle;

        $display("\n=== TC4: ABCDE -> expect 0x19, 0x70 ===");
        do_reset;
        send_symbol(8'h41, 1'b0);
        send_symbol(8'h42, 1'b0);
        send_symbol(8'h43, 1'b0);
        send_symbol(8'h44, 1'b0);
        send_symbol(8'h45, 1'b1);
        wait_idle;

        $display("\n=== TC5: 0xFF (unknown) -> expect no output ===");
        do_reset;
        send_symbol(8'hFF, 1'b1);
        wait_idle;

        $display("\n=== TC6: ABCDEFGH -> expect 0x19,0x77,0x7B,0xE0 ===");
        do_reset;
        send_symbol(8'h41, 1'b0);
        send_symbol(8'h42, 1'b0);
        send_symbol(8'h43, 1'b0);
        send_symbol(8'h44, 1'b0);
        send_symbol(8'h45, 1'b0);
        send_symbol(8'h46, 1'b0);
        send_symbol(8'h47, 1'b0);
        send_symbol(8'h48, 1'b1);
        wait_idle;

        $display("\n=== TC7: A x8 -> expect 0x00, 0x00 ===");
        do_reset;
        send_symbol(8'h41, 1'b0);
        send_symbol(8'h41, 1'b0);
        send_symbol(8'h41, 1'b0);
        send_symbol(8'h41, 1'b0);
        send_symbol(8'h41, 1'b0);
        send_symbol(8'h41, 1'b0);
        send_symbol(8'h41, 1'b0);
        send_symbol(8'h41, 1'b1);
        wait_idle;

        $display("\n=== TC8: H x3 -> expect 0xFF, 0xF8 ===");
        do_reset;
        send_symbol(8'h48, 1'b0);
        send_symbol(8'h48, 1'b0);
        send_symbol(8'h48, 1'b1);
        wait_idle;

        $display("\n=== All test cases complete ===");
        #20;
        $finish;
    end

endmodule
