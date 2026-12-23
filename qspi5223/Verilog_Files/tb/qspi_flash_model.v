`timescale 1ns/1ps

// Behavioral QSPI Flash Memory Model (Simulation-Only)
// Modeled after Winbond W25Q64JV command subset (SPI Mode 0).
// Supports: 06h (WREN), 05h (RDSR1), 03h (READ), 02h (PP),
//           6Bh (Quad Output Fast Read), 32h (Quad Input PP), 20h (Sector Erase).
// Separate IO input, output, and per-bit output-enable signals (no inout port).
module qspi_flash_model #(
    parameter integer MEM_SIZE=16384, // Default simulation capacity: 16 KB
    parameter integer ADDR_BITS=14, // log2(MEM_SIZE)
    parameter integer PAGE_SIZE=256, // 256-byte page size
    parameter integer SECTOR_SIZE=4096, // 4 KB sector size
    parameter[0:0] DEFAULT_QE=1'b1, // Simulation parameter: Quad Enable (1=enabled, 0=disabled)
    parameter integer PROG_BUSY_CYCLES=150, // Simplified internal Page Program busy cycles
    parameter integer ERASE_BUSY_CYCLES=300, // Simplified internal Sector Erase busy cycles
    parameter integer INT_OSC_HALF_NS=5 // Internal behavioral clock half-period (ns)
)(
    input wire cs_n,
    input wire sclk,
    input wire[3:0] io_in,
    output reg[3:0] io_out,
    output reg[3:0] io_oe
);

    // -------------------------------------------------------------------------
    // Flash opcodes
    // -------------------------------------------------------------------------
    localparam[7:0]
        CMD_WRITE_ENABLE=8'h06,
        CMD_READ_STATUS=8'h05,
        CMD_NORMAL_READ=8'h03,
        CMD_QUAD_READ=8'h6B,
        CMD_PAGE_PROGRAM=8'h02,
        CMD_QUAD_PAGE_PROGRAM=8'h32,
        CMD_SECTOR_ERASE=8'h20;

    // -------------------------------------------------------------------------
    // Internal SPI decode states
    // -------------------------------------------------------------------------
    localparam[3:0]
        F_IDLE=4'd0,
        F_CMD=4'd1,
        F_WREN_WAIT=4'd2,
        F_ADDR=4'd3,
        F_DUMMY=4'd4,
        F_READ_STATUS=4'd5,
        F_READ_DATA=4'd6,
        F_QUAD_READ_DATA=4'd7,
        F_PROG_DATA=4'd8,
        F_QUAD_PROG_DATA=4'd9,
        F_ERASE_WAIT=4'd10,
        F_IGNORE=4'd11;

    localparam[1:0]
        COMMIT_NONE=2'd0,
        COMMIT_WREN=2'd1,
        COMMIT_PROG=2'd2,
        COMMIT_ERASE=2'd3;

    // -------------------------------------------------------------------------
    // Memory array, page program buffer, and status registers
    // -------------------------------------------------------------------------
    reg[7:0] mem[0: MEM_SIZE-1];
    reg[7:0] page_buf[0: PAGE_SIZE-1];

    reg wel; // Write Enable Latch (SR1 bit 1)
    reg wip; // Write In Progress   (SR1 bit 0)
    reg qe; // Quad Enable        (SR2 bit 1, initialized from DEFAULT_QE)

    // SPI input/command decoder registers
    reg[3:0] spi_state;
    reg[3:0] addr_next_state;
    reg[4:0] bit_cnt;
    reg[8:0] byte_cnt;
    reg[7:0] cmd_shift;
    reg[23:0] addr_shift;
    reg[23:0] latched_addr;
    reg[7:0] rx_byte_shift;
    reg wren_valid;
    reg prog_valid;
    reg erase_valid;

    // SPI output/shift registers (falling-edge domain)
    reg[7:0] tx_shift;
    reg[2:0] tx_bit_idx;
    reg tx_active;
    reg[23:0] cur_read_addr;
    reg[7:0] next_tx_byte;

    // Internal commit request handshake (single-driver ownership)
    reg commit_req;
    reg[1:0] commit_type;
    reg[23:0] commit_addr;
    reg[8:0] commit_len;

    integer init_i;
    integer commit_k;
    reg[7:0] page_off;
    reg[11:0] sec_off;

    // -------------------------------------------------------------------------
    // Flash memory initialization (all bits erased to 1 / 8'hFF)
    // -------------------------------------------------------------------------
    initial begin
        for (init_i=0;init_i<MEM_SIZE;init_i=init_i+1) begin
            mem[init_i]=8'hFF;
        end
        for (init_i=0;init_i<PAGE_SIZE;init_i=init_i+1) begin
            page_buf[init_i]=8'hFF;
        end

        wel=1'b0;
        wip=1'b0;
        qe=DEFAULT_QE;
        spi_state=F_IDLE;
        addr_next_state=F_IDLE;
        bit_cnt=5'd0;
        byte_cnt=9'd0;
        cmd_shift=8'd0;
        addr_shift=24'd0;
        latched_addr=24'd0;
        rx_byte_shift=8'd0;
        wren_valid=1'b0;
        prog_valid=1'b0;
        erase_valid=1'b0;
        io_out=4'b0000;
        io_oe=4'b0000;
        tx_shift=8'd0;
        tx_bit_idx=3'd0;
        tx_active=1'b0;
        cur_read_addr=24'd0;
        next_tx_byte=8'd0;
        commit_req=1'b0;
        commit_type=COMMIT_NONE;
        commit_addr=24'd0;
        commit_len=9'd0;
    end

    // -------------------------------------------------------------------------
    // Input sampling on SCLK rising edge & transaction commit on CS# rising edge
    // -------------------------------------------------------------------------
    always@(posedge sclk or posedge cs_n) begin
        if (cs_n) begin
            // Check whether completed command triggers WREN, Program, or Erase
            if ((spi_state==F_WREN_WAIT)&&wren_valid&&!wip) begin
                commit_type<=COMMIT_WREN;
                commit_req<=~commit_req;
            end else if (((spi_state==F_PROG_DATA)||(spi_state==F_QUAD_PROG_DATA))&&
                         prog_valid&&(bit_cnt==5'd0)&&wel&&!wip) begin
                commit_type<=COMMIT_PROG;
                commit_addr<=latched_addr;
                commit_len<=byte_cnt;
                commit_req<=~commit_req;
            end else if ((spi_state==F_ERASE_WAIT)&&erase_valid&&wel&&!wip) begin
                commit_type<=COMMIT_ERASE;
                commit_addr<=latched_addr;
                commit_req<=~commit_req;
            end

            // Prepare for next CS# assertion
            spi_state<=F_CMD;
            addr_next_state<=F_IDLE;
            bit_cnt<=5'd0;
            byte_cnt<=9'd0;
            wren_valid<=1'b0;
            prog_valid<=1'b0;
            erase_valid<=1'b0;
        end else begin
            case (spi_state)
                F_IDLE,
                F_CMD: begin
                    cmd_shift<={cmd_shift[6:0], io_in[0]};
                    if (bit_cnt==5'd7) begin
                        bit_cnt<=5'd0;
                        byte_cnt<=9'd0;
                        case ({cmd_shift[6:0], io_in[0]})
                            CMD_WRITE_ENABLE: begin
                                if (!wip) begin
                                    wren_valid<=1'b1;
                                    spi_state<=F_WREN_WAIT;
                                end else begin
                                    spi_state<=F_IGNORE;
                                end
                            end
                            CMD_READ_STATUS: begin
                                spi_state<=F_READ_STATUS;
                            end
                            CMD_NORMAL_READ: begin
                                if (!wip) begin
                                    addr_next_state<=F_READ_DATA;
                                    spi_state<=F_ADDR;
                                end else begin
                                    spi_state<=F_IGNORE;
                                end
                            end
                            CMD_QUAD_READ: begin
                                if (!wip) begin
                                    addr_next_state<=F_DUMMY;
                                    spi_state<=F_ADDR;
                                end else begin
                                    spi_state<=F_IGNORE;
                                end
                            end
                            CMD_PAGE_PROGRAM: begin
                                if (!wip) begin
                                    addr_next_state<=F_PROG_DATA;
                                    spi_state<=F_ADDR;
                                end else begin
                                    spi_state<=F_IGNORE;
                                end
                            end
                            CMD_QUAD_PAGE_PROGRAM: begin
                                if (!wip) begin
                                    addr_next_state<=F_QUAD_PROG_DATA;
                                    spi_state<=F_ADDR;
                                end else begin
                                    spi_state<=F_IGNORE;
                                end
                            end
                            CMD_SECTOR_ERASE: begin
                                if (!wip) begin
                                    addr_next_state<=F_ERASE_WAIT;
                                    spi_state<=F_ADDR;
                                end else begin
                                    spi_state<=F_IGNORE;
                                end
                            end
                            default: begin
                                spi_state<=F_IGNORE;
                            end
                        endcase
                    end else begin
                        bit_cnt<=bit_cnt+5'd1;
                    end
                end

                F_WREN_WAIT: begin
                    // Extra clocks invalidate WREN per W25Q64JV specification
                    wren_valid<=1'b0;
                    spi_state<=F_IGNORE;
                end

                F_ADDR: begin
                    addr_shift<={addr_shift[22:0], io_in[0]};
                    if (bit_cnt==5'd23) begin
                        latched_addr<={addr_shift[22:0], io_in[0]};
                        bit_cnt<=5'd0;
                        byte_cnt<=9'd0;
                        prog_valid<=1'b0;
                        erase_valid<=(addr_next_state==F_ERASE_WAIT);
                        if (((addr_next_state==F_DUMMY)||
                             (addr_next_state==F_QUAD_PROG_DATA))&&!qe) begin
                            // Quad operations disabled when QE = 0
                            spi_state<=F_IGNORE;
                        end else begin
                            spi_state<=addr_next_state;
                        end
                    end else begin
                        bit_cnt<=bit_cnt+5'd1;
                    end
                end

                F_DUMMY: begin
                    if (bit_cnt==5'd7) begin
                        bit_cnt<=5'd0;
                        spi_state<=F_QUAD_READ_DATA;
                    end else begin
                        bit_cnt<=bit_cnt+5'd1;
                    end
                end

                F_PROG_DATA: begin
                    rx_byte_shift<={rx_byte_shift[6:0], io_in[0]};
                    if (bit_cnt==5'd7) begin
                        page_buf[byte_cnt[7:0]]<={rx_byte_shift[6:0], io_in[0]};
                        if (byte_cnt<PAGE_SIZE) begin
                            byte_cnt<=byte_cnt+9'd1;
                        end
                        prog_valid<=1'b1;
                        bit_cnt<=5'd0;
                    end else begin
                        bit_cnt<=bit_cnt+5'd1;
                    end
                end

                F_QUAD_PROG_DATA: begin
                    if (bit_cnt==5'd0) begin
                        rx_byte_shift[7:4]<=io_in[3:0];
                        bit_cnt<=5'd1;
                    end else begin
                        page_buf[byte_cnt[7:0]]<={rx_byte_shift[7:4], io_in[3:0]};
                        if (byte_cnt<PAGE_SIZE) begin
                            byte_cnt<=byte_cnt+9'd1;
                        end
                        prog_valid<=1'b1;
                        bit_cnt<=5'd0;
                    end
                end

                F_ERASE_WAIT: begin
                    // Extra clocks invalidate Sector Erase
                    erase_valid<=1'b0;
                    spi_state<=F_IGNORE;
                end

                F_READ_STATUS,
                F_READ_DATA,
                F_QUAD_READ_DATA,
                F_IGNORE: begin
                    // Output-only or ignored states
                end

                default: begin
                    spi_state<=F_IGNORE;
                end
            endcase
        end
    end

    // -------------------------------------------------------------------------
    // Output driving on SCLK falling edge & tri-state release on CS# rising edge
    // -------------------------------------------------------------------------
    always@(negedge sclk or posedge cs_n) begin
        if (cs_n) begin
            io_oe<=4'b0000;
            io_out<=4'b0000;
            tx_shift<=8'd0;
            tx_bit_idx<=3'd0;
            tx_active<=1'b0;
            cur_read_addr<=24'd0;
            next_tx_byte<=8'd0;
        end else begin
            case (spi_state)
                F_READ_STATUS: begin
                    io_oe<=4'b0010; // Drive IO1 (MISO)
                    if (!tx_active||(tx_bit_idx==3'd0)) begin
                        next_tx_byte={6'b000000, wel, wip};
                        io_out<={2'b00, next_tx_byte[7], 1'b0};
                        tx_shift<={next_tx_byte[6:0], 1'b0};
                        tx_bit_idx<=3'd1;
                        tx_active<=1'b1;
                    end else begin
                        io_out<={2'b00, tx_shift[7], 1'b0};
                        tx_shift<={tx_shift[6:0], 1'b0};
                        if (tx_bit_idx==3'd7) begin
                            tx_bit_idx<=3'd0;
                        end else begin
                            tx_bit_idx<=tx_bit_idx+3'd1;
                        end
                    end
                end

                F_READ_DATA: begin
                    io_oe<=4'b0010; // Drive IO1 (MISO)
                    if (!tx_active) begin
                        next_tx_byte=mem[latched_addr[ADDR_BITS-1:0]];
                        io_out<={2'b00, next_tx_byte[7], 1'b0};
                        tx_shift<={next_tx_byte[6:0], 1'b0};
                        cur_read_addr<=latched_addr+24'd1;
                        tx_bit_idx<=3'd1;
                        tx_active<=1'b1;
                    end else if (tx_bit_idx==3'd0) begin
                        next_tx_byte=mem[cur_read_addr[ADDR_BITS-1:0]];
                        io_out<={2'b00, next_tx_byte[7], 1'b0};
                        tx_shift<={next_tx_byte[6:0], 1'b0};
                        cur_read_addr<=cur_read_addr+24'd1;
                        tx_bit_idx<=3'd1;
                    end else begin
                        io_out<={2'b00, tx_shift[7], 1'b0};
                        tx_shift<={tx_shift[6:0], 1'b0};
                        if (tx_bit_idx==3'd7) begin
                            tx_bit_idx<=3'd0;
                        end else begin
                            tx_bit_idx<=tx_bit_idx+3'd1;
                        end
                    end
                end

                F_QUAD_READ_DATA: begin
                    io_oe<=4'b1111; // Drive all 4 IO lanes
                    if (!tx_active) begin
                        next_tx_byte=mem[latched_addr[ADDR_BITS-1:0]];
                        io_out<=next_tx_byte[7:4];
                        tx_shift<={next_tx_byte[3:0], 4'b0000};
                        cur_read_addr<=latched_addr+24'd1;
                        tx_bit_idx<=3'd1;
                        tx_active<=1'b1;
                    end else if (tx_bit_idx==3'd0) begin
                        next_tx_byte=mem[cur_read_addr[ADDR_BITS-1:0]];
                        io_out<=next_tx_byte[7:4];
                        tx_shift<={next_tx_byte[3:0], 4'b0000};
                        cur_read_addr<=cur_read_addr+24'd1;
                        tx_bit_idx<=3'd1;
                    end else begin
                        io_out<=tx_shift[7:4];
                        tx_bit_idx<=3'd0;
                    end
                end

                default: begin
                    io_oe<=4'b0000;
                    io_out<=4'b0000;
                    tx_active<=1'b0;
                end
            endcase
        end
    end

    // -------------------------------------------------------------------------
    // Internal behavioral program/erase busy timing & NOR array updates
    // -------------------------------------------------------------------------
    always begin
        @(commit_req);
        if (commit_type==COMMIT_WREN) begin
            wel<=1'b1;
        end else if (commit_type==COMMIT_PROG) begin
            wip<=1'b1;
            repeat (PROG_BUSY_CYCLES) begin
                #(2*INT_OSC_HALF_NS);
            end
            for (commit_k=0;commit_k<commit_len;commit_k=commit_k+1) begin
                page_off=commit_addr[7:0]+commit_k;
                // Realistic NOR flash programming: bits can only transition 1 -> 0
                mem[{commit_addr[ADDR_BITS-1:8], page_off}]=
                    mem[{commit_addr[ADDR_BITS-1:8], page_off}]&page_buf[commit_k];
            end
            wip<=1'b0;
            wel<=1'b0;
        end else if (commit_type==COMMIT_ERASE) begin
            wip<=1'b1;
            repeat (ERASE_BUSY_CYCLES) begin
                #(2*INT_OSC_HALF_NS);
            end
            for (commit_k=0;commit_k<SECTOR_SIZE;commit_k=commit_k+1) begin
                sec_off=commit_k;
                mem[{commit_addr[ADDR_BITS-1:12], sec_off}]=8'hFF;
            end
            wip<=1'b0;
            wel<=1'b0;
        end
    end

endmodule
