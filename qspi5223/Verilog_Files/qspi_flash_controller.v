`timescale 1ns/1ps

// Synthesizable QSPI Flash Master Controller (SPI Mode 0: CPOL=0, CPHA=0)
// Protocol Reference: Winbond W25Q64JV (1-1-1 and 1-1-4 commands)
// Explicit IO control signals (no inout) for eSim/NgVeri compatibility.
module qspi_flash_controller #(
    parameter[15:0] CLK_DIV=16'd2, // System clk cycles per SCLK half-period (>= 1)
    parameter[7:0] MAX_TRANSFER_LEN=8'd16 // Configurable maximum data bytes per transaction
)(
    // Host-side interface
    input wire clk,
    input wire rst_n,
    input wire start,

    input wire[2:0] operation,
    input wire[23:0] address,
    input wire[7:0] transfer_len,

    input wire[7:0] tx_data,
    input wire tx_valid,
    output wire tx_ready,

    output reg[7:0] rx_data,
    output reg rx_valid,
    input wire rx_ready,

    output reg busy,
    output reg done,
    output reg error,

    // Flash-side explicit bidirectional interface
    output reg flash_cs_n,
    output reg flash_sclk,
    output reg[3:0] flash_io_out,
    output reg[3:0] flash_io_oe,
    input wire[3:0] flash_io_in
);

    // -------------------------------------------------------------------------
    // Operation encodings and W25Q64JV opcodes
    // -------------------------------------------------------------------------
    localparam[2:0]
        OP_WRITE_ENABLE=3'b000,
        OP_READ_STATUS=3'b001,
        OP_NORMAL_READ=3'b010,
        OP_QUAD_READ=3'b011,
        OP_PAGE_PROGRAM=3'b100,
        OP_QUAD_PAGE_PROGRAM=3'b101,
        OP_SECTOR_ERASE=3'b110,
        OP_INVALID=3'b111;

    localparam[7:0]
        CMD_WRITE_ENABLE=8'h06,
        CMD_READ_STATUS=8'h05,
        CMD_NORMAL_READ=8'h03,
        CMD_QUAD_READ=8'h6B,
        CMD_PAGE_PROGRAM=8'h02,
        CMD_QUAD_PAGE_PROGRAM=8'h32,
        CMD_SECTOR_ERASE=8'h20;

    // -------------------------------------------------------------------------
    // FSM states
    // -------------------------------------------------------------------------
    localparam[3:0]
        ST_IDLE=4'd0,
        ST_CS_SETUP=4'd1,
        ST_TX_CMD=4'd2,
        ST_TX_ADDR=4'd3,
        ST_DUMMY=4'd4,
        ST_LOAD_TX=4'd5,
        ST_TX_DATA=4'd6,
        ST_RX_DATA=4'd7,
        ST_PUSH_RX=4'd8,
        ST_CS_HOLD=4'd9,
        ST_DONE=4'd10,
        ST_ERROR=4'd11;

    localparam[15:0] HALF_SCLK_TICKS_M1=(CLK_DIV<=16'd1)?16'd0:(CLK_DIV-16'd1);
    localparam[7:0] EFF_MAX_LEN=(MAX_TRANSFER_LEN==8'd0)?8'd1: MAX_TRANSFER_LEN;

    // -------------------------------------------------------------------------
    // Internal registers
    // -------------------------------------------------------------------------
    reg[3:0] state;
    reg[15:0] clk_cnt;
    reg sclk_phase; // 0: SCLK low half-period, 1: SCLK high half-period
    reg[4:0] bit_cnt; // Bit/nibble cycles remaining in current SPI phase
    reg[7:0] bytes_rem; // Remaining data bytes in current transaction

    reg[23:0] shift_24; // Shift register for 8-bit opcode and 24-bit address
    reg[7:0] data_shift; // Shift register for TX/RX data bytes
    reg[23:0] addr_reg; // Latched flash address

    // Latched command attributes
    reg op_has_addr_reg;
    reg op_has_dummy_reg;
    reg op_has_data_reg;
    reg op_is_write_reg;
    reg op_is_quad_reg;

    // -------------------------------------------------------------------------
    // Combinational command decoder & request validator
    // -------------------------------------------------------------------------
    reg[7:0] dec_cmd_opcode;
    reg dec_has_addr;
    reg dec_has_dummy;
    reg dec_has_data;
    reg dec_is_write;
    reg dec_is_quad;
    reg dec_invalid_op;

    wire[8:0] page_end_offset;
    wire dec_req_invalid;
    wire half_period_done;

    always@(*) begin
        dec_cmd_opcode=8'h00;
        dec_has_addr=1'b0;
        dec_has_dummy=1'b0;
        dec_has_data=1'b0;
        dec_is_write=1'b0;
        dec_is_quad=1'b0;
        dec_invalid_op=1'b0;

        case (operation)
            OP_WRITE_ENABLE: begin
                dec_cmd_opcode=CMD_WRITE_ENABLE;
            end
            OP_READ_STATUS: begin
                dec_cmd_opcode=CMD_READ_STATUS;
                dec_has_data=1'b1;
            end
            OP_NORMAL_READ: begin
                dec_cmd_opcode=CMD_NORMAL_READ;
                dec_has_addr=1'b1;
                dec_has_data=1'b1;
            end
            OP_QUAD_READ: begin
                dec_cmd_opcode=CMD_QUAD_READ;
                dec_has_addr=1'b1;
                dec_has_dummy=1'b1;
                dec_has_data=1'b1;
                dec_is_quad=1'b1;
            end
            OP_PAGE_PROGRAM: begin
                dec_cmd_opcode=CMD_PAGE_PROGRAM;
                dec_has_addr=1'b1;
                dec_has_data=1'b1;
                dec_is_write=1'b1;
            end
            OP_QUAD_PAGE_PROGRAM: begin
                dec_cmd_opcode=CMD_QUAD_PAGE_PROGRAM;
                dec_has_addr=1'b1;
                dec_has_data=1'b1;
                dec_is_write=1'b1;
                dec_is_quad=1'b1;
            end
            OP_SECTOR_ERASE: begin
                dec_cmd_opcode=CMD_SECTOR_ERASE;
                dec_has_addr=1'b1;
            end
            OP_INVALID: begin
                dec_invalid_op=1'b1;
            end
            default: begin
                dec_invalid_op=1'b1;
            end
        endcase
    end

    // Prevent page program from wrapping across a 256-byte page boundary
    assign page_end_offset={1'b0, address[7:0]}+{1'b0, transfer_len};

    assign dec_req_invalid=
        dec_invalid_op||
        (dec_has_data&&((transfer_len==8'd0)||(transfer_len>EFF_MAX_LEN)))||
        (dec_is_write&&(page_end_offset>9'd256));

    assign half_period_done=(clk_cnt==HALF_SCLK_TICKS_M1);
    assign tx_ready=(state==ST_LOAD_TX);

    // -------------------------------------------------------------------------
    // Main FSM: command sequencing, data transfer, and IO direction control
    // -------------------------------------------------------------------------
    always@(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state<=ST_IDLE;
            clk_cnt<=16'd0;
            sclk_phase<=1'b0;
            bit_cnt<=5'd0;
            bytes_rem<=8'd0;
            shift_24<=24'd0;
            data_shift<=8'd0;
            addr_reg<=24'd0;
            op_has_addr_reg<=1'b0;
            op_has_dummy_reg<=1'b0;
            op_has_data_reg<=1'b0;
            op_is_write_reg<=1'b0;
            op_is_quad_reg<=1'b0;
            rx_data<=8'd0;
            rx_valid<=1'b0;
            busy<=1'b0;
            done<=1'b0;
            error<=1'b0;
            flash_cs_n<=1'b1;
            flash_sclk<=1'b0;
            flash_io_out<=4'b0000;
            flash_io_oe<=4'b0000;
        end else begin
            // Default single-cycle pulse behavior
            done<=1'b0;
            error<=1'b0;

            case (state)
                // -------------------------------------------------------------
                ST_IDLE: begin
                    flash_cs_n<=1'b1;
                    flash_sclk<=1'b0;
                    flash_io_oe<=4'b0000;
                    flash_io_out<=4'b0000;
                    clk_cnt<=16'd0;
                    sclk_phase<=1'b0;

                    if (start) begin
                        if (dec_req_invalid) begin
                            busy<=1'b1;
                            state<=ST_ERROR;
                        end else begin
                            busy<=1'b1;
                            addr_reg<=address;
                            bytes_rem<=transfer_len;
                            op_has_addr_reg<=dec_has_addr;
                            op_has_dummy_reg<=dec_has_dummy;
                            op_has_data_reg<=dec_has_data;
                            op_is_write_reg<=dec_is_write;
                            op_is_quad_reg<=dec_is_quad;

                            flash_cs_n<=1'b0;
                            flash_io_oe<=4'b0001;
                            flash_io_out<={3'b000, dec_cmd_opcode[7]};
                            shift_24<={dec_cmd_opcode[6:0], 17'd0};
                            bit_cnt<=5'd7;
                            state<=ST_CS_SETUP;
                        end
                    end else begin
                        busy<=1'b0;
                    end
                end

                // -------------------------------------------------------------
                ST_CS_SETUP: begin
                    if (half_period_done) begin
                        clk_cnt<=16'd0;
                        sclk_phase<=1'b0;
                        state<=ST_TX_CMD;
                    end else begin
                        clk_cnt<=clk_cnt+16'd1;
                    end
                end

                // -------------------------------------------------------------
                ST_TX_CMD: begin
                    if (!half_period_done) begin
                        clk_cnt<=clk_cnt+16'd1;
                    end else begin
                        clk_cnt<=16'd0;
                        if (!sclk_phase) begin
                            // Rising edge: flash samples IO0
                            flash_sclk<=1'b1;
                            sclk_phase<=1'b1;
                        end else begin
                            // Falling edge: shift next opcode bit or advance phase
                            flash_sclk<=1'b0;
                            sclk_phase<=1'b0;
                            if (bit_cnt!=5'd0) begin
                                bit_cnt<=bit_cnt-5'd1;
                                flash_io_out<={3'b000, shift_24[23]};
                                shift_24<={shift_24[22:0], 1'b0};
                            end else if (op_has_addr_reg) begin
                                bit_cnt<=5'd23;
                                flash_io_oe<=4'b0001;
                                flash_io_out<={3'b000, addr_reg[23]};
                                shift_24<={addr_reg[22:0], 1'b0};
                                state<=ST_TX_ADDR;
                            end else if (op_has_data_reg) begin
                                bit_cnt<=5'd7; // READ_STATUS is single-lane
                                flash_io_oe<=4'b0000;
                                flash_io_out<=4'b0000;
                                state<=ST_RX_DATA;
                            end else begin
                                flash_io_oe<=4'b0000;
                                flash_io_out<=4'b0000;
                                state<=ST_CS_HOLD;
                            end
                        end
                    end
                end

                // -------------------------------------------------------------
                ST_TX_ADDR: begin
                    if (!half_period_done) begin
                        clk_cnt<=clk_cnt+16'd1;
                    end else begin
                        clk_cnt<=16'd0;
                        if (!sclk_phase) begin
                            flash_sclk<=1'b1;
                            sclk_phase<=1'b1;
                        end else begin
                            flash_sclk<=1'b0;
                            sclk_phase<=1'b0;
                            if (bit_cnt!=5'd0) begin
                                bit_cnt<=bit_cnt-5'd1;
                                flash_io_out<={3'b000, shift_24[23]};
                                shift_24<={shift_24[22:0], 1'b0};
                            end else if (op_has_dummy_reg) begin
                                bit_cnt<=5'd7; // 8 dummy SCLK cycles for 6Bh
                                flash_io_oe<=4'b0000;
                                flash_io_out<=4'b0000;
                                state<=ST_DUMMY;
                            end else if (!op_has_data_reg) begin
                                flash_io_oe<=4'b0000;
                                flash_io_out<=4'b0000;
                                state<=ST_CS_HOLD;
                            end else if (op_is_write_reg) begin
                                flash_io_oe<=op_is_quad_reg?4'b1111: 4'b0001;
                                flash_io_out<=4'b0000;
                                state<=ST_LOAD_TX;
                            end else begin
                                bit_cnt<=5'd7;
                                flash_io_oe<=4'b0000;
                                flash_io_out<=4'b0000;
                                state<=ST_RX_DATA;
                            end
                        end
                    end
                end

                // -------------------------------------------------------------
                ST_DUMMY: begin
                    if (!half_period_done) begin
                        clk_cnt<=clk_cnt+16'd1;
                    end else begin
                        clk_cnt<=16'd0;
                        if (!sclk_phase) begin
                            flash_sclk<=1'b1;
                            sclk_phase<=1'b1;
                        end else begin
                            flash_sclk<=1'b0;
                            sclk_phase<=1'b0;
                            if (bit_cnt!=5'd0) begin
                                bit_cnt<=bit_cnt-5'd1;
                            end else begin
                                bit_cnt<=op_is_quad_reg?5'd1: 5'd7;
                                state<=ST_RX_DATA;
                            end
                        end
                    end
                end

                // -------------------------------------------------------------
                ST_LOAD_TX: begin
                    flash_sclk<=1'b0;
                    sclk_phase<=1'b0;
                    clk_cnt<=16'd0;
                    flash_io_oe<=op_is_quad_reg?4'b1111: 4'b0001;

                    if (tx_valid) begin
                        bytes_rem<=bytes_rem-8'd1;
                        if (op_is_quad_reg) begin
                            bit_cnt<=5'd1;
                            flash_io_out<=tx_data[7:4];
                            data_shift<={tx_data[3:0], 4'b0000};
                        end else begin
                            bit_cnt<=5'd7;
                            flash_io_out<={3'b000, tx_data[7]};
                            data_shift<={tx_data[6:0], 1'b0};
                        end
                        state<=ST_TX_DATA;
                    end
                end

                // -------------------------------------------------------------
                ST_TX_DATA: begin
                    if (!half_period_done) begin
                        clk_cnt<=clk_cnt+16'd1;
                    end else begin
                        clk_cnt<=16'd0;
                        if (!sclk_phase) begin
                            flash_sclk<=1'b1;
                            sclk_phase<=1'b1;
                        end else begin
                            flash_sclk<=1'b0;
                            sclk_phase<=1'b0;
                            if (bit_cnt!=5'd0) begin
                                bit_cnt<=bit_cnt-5'd1;
                                if (op_is_quad_reg) begin
                                    flash_io_out<=data_shift[7:4];
                                    data_shift<={data_shift[3:0], 4'b0000};
                                end else begin
                                    flash_io_out<={3'b000, data_shift[7]};
                                    data_shift<={data_shift[6:0], 1'b0};
                                end
                            end else if (bytes_rem!=8'd0) begin
                                state<=ST_LOAD_TX;
                            end else begin
                                flash_io_oe<=4'b0000;
                                flash_io_out<=4'b0000;
                                state<=ST_CS_HOLD;
                            end
                        end
                    end
                end

                // -------------------------------------------------------------
                ST_RX_DATA: begin
                    if (!half_period_done) begin
                        clk_cnt<=clk_cnt+16'd1;
                    end else begin
                        clk_cnt<=16'd0;
                        if (!sclk_phase) begin
                            // Rising edge: sample incoming data from flash
                            flash_sclk<=1'b1;
                            sclk_phase<=1'b1;
                            if (op_is_quad_reg) begin
                                data_shift<={data_shift[3:0], flash_io_in};
                            end else begin
                                data_shift<={data_shift[6:0], flash_io_in[1]};
                            end
                        end else begin
                            // Falling edge: flash prepares next bit/nibble
                            flash_sclk<=1'b0;
                            sclk_phase<=1'b0;
                            if (bit_cnt!=5'd0) begin
                                bit_cnt<=bit_cnt-5'd1;
                            end else begin
                                rx_data<=data_shift;
                                rx_valid<=1'b1;
                                bytes_rem<=bytes_rem-8'd1;
                                state<=ST_PUSH_RX;
                            end
                        end
                    end
                end

                // -------------------------------------------------------------
                ST_PUSH_RX: begin
                    flash_sclk<=1'b0;
                    sclk_phase<=1'b0;
                    clk_cnt<=16'd0;

                    if (rx_valid&&rx_ready) begin
                        rx_valid<=1'b0;
                        if (bytes_rem!=8'd0) begin
                            bit_cnt<=op_is_quad_reg?5'd1: 5'd7;
                            state<=ST_RX_DATA;
                        end else begin
                            state<=ST_CS_HOLD;
                        end
                    end
                end

                // -------------------------------------------------------------
                ST_CS_HOLD: begin
                    flash_sclk<=1'b0;
                    flash_io_oe<=4'b0000;
                    flash_io_out<=4'b0000;
                    if (half_period_done) begin
                        clk_cnt<=16'd0;
                        flash_cs_n<=1'b1;
                        state<=ST_DONE;
                    end else begin
                        clk_cnt<=clk_cnt+16'd1;
                    end
                end

                // -------------------------------------------------------------
                ST_DONE: begin
                    flash_cs_n<=1'b1;
                    flash_sclk<=1'b0;
                    flash_io_oe<=4'b0000;
                    flash_io_out<=4'b0000;
                    busy<=1'b0;
                    done<=1'b1;
                    state<=ST_IDLE;
                end

                // -------------------------------------------------------------
                ST_ERROR: begin
                    flash_cs_n<=1'b1;
                    flash_sclk<=1'b0;
                    flash_io_oe<=4'b0000;
                    flash_io_out<=4'b0000;
                    busy<=1'b0;
                    error<=1'b1;
                    state<=ST_IDLE;
                end

                default: begin
                    state<=ST_IDLE;
                end
            endcase
        end
    end

endmodule
