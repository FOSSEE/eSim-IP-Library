`timescale 1ns / 1ps

module lin_master #(
    parameter CLKS_PER_BIT=16
) (
    input wire clk,
    input wire reset,
    input wire start,

    // To/From LIN Bus
    input wire lin_bus,
    output wire master_drive_low,

    // Status and Data Output
    output reg [31:0] response_data,
    output reg response_valid,
    output reg checksum_error,
    output reg busy
);

    // FSM States
    localparam IDLE=4'd0;
    localparam BREAK=4'd1;
    localparam BREAK_DELIMITER=4'd2;
    localparam SEND_SYNC=4'd3;
    localparam SEND_PID=4'd4;
    localparam WAIT_RESPONSE=4'd5;
    localparam RECEIVE_DATA0=4'd6;
    localparam RECEIVE_DATA1=4'd7;
    localparam RECEIVE_DATA2=4'd8;
    localparam RECEIVE_DATA3=4'd9;
    localparam RECEIVE_CHECKSUM=4'd10;
    localparam CHECK_RESPONSE=4'd11;
    localparam DONE=4'd12;

    reg [3:0] state;

    // Internal Signals
    reg [15:0] clk_count;

    // Break control
    reg force_break;

    // UART TX Control
    reg uart_tx_start;
    reg [7:0] uart_tx_data;
    wire uart_tx_out;
    wire uart_tx_busy;
    wire uart_tx_done;

    lin_uart_tx #(
        .CLKS_PER_BIT (CLKS_PER_BIT)
    ) tx_inst (
        .clk (clk),
        .reset (reset),
        .start (uart_tx_start),
        .data (uart_tx_data),
        .tx (uart_tx_out),
        .busy (uart_tx_busy),
        .done (uart_tx_done)
    );

    // UART RX Control
    wire [7:0] uart_rx_data;
    wire uart_rx_valid;
    // The Master should only enable its UART RX when waiting for or receiving a response.
    // Otherwise, its own Break/Sync/PID transmissions will cause framing errors in the RX module.
    wire uart_rx_reset=reset|(state==IDLE)|(state==BREAK)|(state==BREAK_DELIMITER)|(state==SEND_SYNC)|(state==SEND_PID);

    // UART RX Instantiation
    lin_uart_rx #(
        .CLKS_PER_BIT (CLKS_PER_BIT)
    ) uart_rx_inst (
        .clk (clk),
        .reset (uart_rx_reset),
        .rx (lin_bus),
        .data (uart_rx_data),
        .valid (uart_rx_valid)
    );

    // PID Generator (ID = 6'h10)
    wire [7:0] generated_pid;
    lin_pid pid_gen (
        .id (6'h10),
        .pid (generated_pid)
    );

    // Checksum Checker
    wire [7:0] calculated_checksum;
    lin_checksum chk_inst (
        .pid (generated_pid),
        .data0 (response_data[7:0]),
        .data1 (response_data[15:8]),
        .data2 (response_data[23:16]),
        .data3 (response_data[31:24]),
        .checksum (calculated_checksum)
    );

    // Output mapping: Pull low if forcing break or if UART TX is transmitting a 0.
    assign master_drive_low=force_break|(~uart_tx_out);

    always @(posedge clk) begin
        if (reset) begin
            state<=IDLE;
            response_data<=32'h0;
            response_valid<=1'b0;
            checksum_error<=1'b0;
            busy<=1'b0;
            clk_count<=0;
            force_break<=1'b0;
            uart_tx_start<=1'b0;
            uart_tx_data<=8'h00;
        end else begin
            uart_tx_start<=1'b0; // Default clear

            case (state)
                IDLE: begin
                    busy<=1'b0;
                    force_break<=1'b0;
                    // Do not clear response_valid here, so it stays high for the graph!
                    if (start) begin
                        busy<=1'b1;
                        checksum_error<=1'b0;
                        response_valid<=1'b0; // Clear on next start
                        state<=BREAK;
                        clk_count<=0;
                        force_break<=1'b1;
                    end
                end

                BREAK: begin
                    // 13 bits of dominant state (low)
                    if (clk_count<(13*CLKS_PER_BIT)-1) begin
                        clk_count<=clk_count+1;
                    end else begin
                        clk_count<=0;
                        force_break<=1'b0; // Switch to delimiter
                        state<=BREAK_DELIMITER;
                    end
                end

                BREAK_DELIMITER: begin
                    // 1 bit of recessive state (high)
                    if (clk_count<CLKS_PER_BIT-1) begin
                        clk_count<=clk_count+1;
                    end else begin
                        state<=SEND_SYNC;
                        uart_tx_data<=8'h55;
                        uart_tx_start<=1'b1;
                    end
                end

                SEND_SYNC: begin
                    if (uart_tx_done) begin
                        state<=SEND_PID;
                        uart_tx_data<=generated_pid;
                        uart_tx_start<=1'b1;
                    end
                end

                SEND_PID: begin
                    if (uart_tx_done) begin
                        state<=WAIT_RESPONSE;
                    end
                end

                WAIT_RESPONSE: begin
                    // In a real system, there should be a timeout here.
                    // For this educational project, we just wait.
                    if (uart_rx_valid) begin
                        response_data[7:0]<=uart_rx_data;
                        state<=RECEIVE_DATA1;
                    end
                end

                RECEIVE_DATA1: begin
                    if (uart_rx_valid) begin
                        response_data[15:8]<=uart_rx_data;
                        state<=RECEIVE_DATA2;
                    end
                end

                RECEIVE_DATA2: begin
                    if (uart_rx_valid) begin
                        response_data[23:16]<=uart_rx_data;
                        state<=RECEIVE_DATA3;
                    end
                end

                RECEIVE_DATA3: begin
                    if (uart_rx_valid) begin
                        response_data[31:24]<=uart_rx_data;
                        state<=RECEIVE_CHECKSUM;
                    end
                end

                RECEIVE_CHECKSUM: begin
                    if (uart_rx_valid) begin
                        // Store received checksum temporarily
                        // For checking we need to compare uart_rx_data with calculated_checksum
                        // But calculated_checksum needs response_data, which is now fully populated.
                        state<=CHECK_RESPONSE;
                        uart_tx_data<=uart_rx_data; // Reuse register to store received checksum
                    end
                end

                CHECK_RESPONSE: begin
                    if (uart_tx_data==calculated_checksum) begin
                        checksum_error<=1'b0;
                        response_valid<=1'b1;
                    end else begin
                        checksum_error<=1'b1;
                        response_valid<=1'b0;
                    end
                    state<=DONE;
                end

                DONE: begin
                    state<=IDLE;
                end

                default :state<=IDLE;
            endcase
        end
    end

endmodule
