`timescale 1ns / 1ps

module lin_slave #(
    parameter CLKS_PER_BIT=16
) (
    input wire clk,
    input wire reset,

    // To/From LIN Bus
    input wire lin_bus,
    output wire slave_drive_low
);

    // FSM States
    localparam IDLE=4'd0;
    localparam DETECT_BREAK=4'd1;
    localparam WAIT_SYNC=4'd2;
    localparam WAIT_PID=4'd3;
    localparam CHECK_PID=4'd4;
    localparam SEND_DATA0=4'd5;
    localparam SEND_DATA1=4'd6;
    localparam SEND_DATA2=4'd7;
    localparam SEND_DATA3=4'd8;
    localparam SEND_CHECKSUM=4'd9;

    reg [3:0] state;
    reg [15:0] low_count;

    // UART TX Control
    reg uart_tx_start;
    reg [7:0] uart_tx_data;
    wire uart_tx_out;
    wire uart_tx_done;

    lin_uart_tx #(
        .CLKS_PER_BIT (CLKS_PER_BIT)
    ) tx_inst (
        .clk (clk),
        .reset (reset),
        .start (uart_tx_start),
        .data (uart_tx_data),
        .tx (uart_tx_out),
        /* verilator lint_off PINCONNECTEMPTY */ .busy () /* verilator lint_on PINCONNECTEMPTY */,
        .done (uart_tx_done)
    );

    // UART RX Control
    wire [7:0] uart_rx_data;
    wire uart_rx_valid;

    lin_uart_rx #(
        .CLKS_PER_BIT (CLKS_PER_BIT)
    ) rx_inst (
        .clk (clk),
        .reset (reset|(state==DETECT_BREAK)),
        .rx (lin_bus),
        .data (uart_rx_data),
        .valid (uart_rx_valid)
    );

    // Reference PID for ID 6'h10
    wire [7:0] target_pid;
    lin_pid pid_gen (
        .id (6'h10),
        .pid (target_pid)
    );

    // Fixed Response Data
    wire [7:0] fixed_data0=8'hCD;
    wire [7:0] fixed_data1=8'hAB;
    wire [7:0] fixed_data2=8'h34;
    wire [7:0] fixed_data3=8'h12;

    // Checksum Generator
    wire [7:0] generated_checksum;
    lin_checksum chk_inst (
        .pid (target_pid),
        .data0 (fixed_data0),
        .data1 (fixed_data1),
        .data2 (fixed_data2),
        .data3 (fixed_data3),
        .checksum (generated_checksum)
    );

    // Output mapping
    assign slave_drive_low=~uart_tx_out;

    always @(posedge clk) begin
        if (reset) begin
            state<=IDLE;
            low_count<=0;
            uart_tx_start<=1'b0;
            uart_tx_data<=8'h00;
        end else begin
            uart_tx_start<=1'b0; // Default clear

            case (state)
                IDLE: begin
                    if (lin_bus==1'b0) begin
                        state<=DETECT_BREAK;
                        low_count<=1;
                    end
                end

                DETECT_BREAK: begin
                    if (lin_bus==1'b0) begin
                        if (low_count<(11*CLKS_PER_BIT)) begin // Typical break detect is >= 11 bits
                            low_count<=low_count+1;
                        end
                    end else begin
                        // Rising edge detected
                        if (low_count>=(11*CLKS_PER_BIT)) begin
                            state<=WAIT_SYNC;
                        end else begin
                            state<=IDLE; // False break
                        end
                        low_count<=0;
                    end
                end

                WAIT_SYNC: begin
                    if (uart_rx_valid) begin
                        if (uart_rx_data==8'h55) begin
                            state<=WAIT_PID;
                        end else begin
                            state<=IDLE; // Error
                        end
                    end
                end

                WAIT_PID: begin
                    if (uart_rx_valid) begin
                        if (uart_rx_data==target_pid) begin
                            state<=SEND_DATA0;
                            uart_tx_data<=fixed_data0;
                            uart_tx_start<=1'b1;
                        end else begin
                            state<=IDLE; // Wrong PID, ignore
                        end
                    end
                end

                SEND_DATA0: begin
                    if (uart_tx_done) begin
                        state<=SEND_DATA1;
                        uart_tx_data<=fixed_data1;
                        uart_tx_start<=1'b1;
                    end
                end

                SEND_DATA1: begin
                    if (uart_tx_done) begin
                        state<=SEND_DATA2;
                        uart_tx_data<=fixed_data2;
                        uart_tx_start<=1'b1;
                    end
                end

                SEND_DATA2: begin
                    if (uart_tx_done) begin
                        state<=SEND_DATA3;
                        uart_tx_data<=fixed_data3;
                        uart_tx_start<=1'b1;
                    end
                end

                SEND_DATA3: begin
                    if (uart_tx_done) begin
                        state<=SEND_CHECKSUM;
                        uart_tx_data<=generated_checksum;
                        uart_tx_start<=1'b1;
                    end
                end

                SEND_CHECKSUM: begin
                    if (uart_tx_done) begin
                        state<=IDLE; // Transaction complete
                    end
                end

                default :state<=IDLE;
            endcase
        end
    end

endmodule
