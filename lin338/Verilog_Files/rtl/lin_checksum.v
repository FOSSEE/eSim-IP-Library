`timescale 1ns / 1ps

module lin_checksum (
    input wire [7:0] pid,
    input wire [7:0] data0,
    input wire [7:0] data1,
    input wire [7:0] data2,
    input wire [7:0] data3,
    output wire [7:0] checksum
);

    // Enhanced Checksum calculation:
    // In LIN, the checksum is calculated by adding the bytes (with carry wrapped around)
    // and then inverting the final result. Enhanced includes the PID.

    wire [8:0] sum1=pid+data0;
    wire [7:0] wrap1=sum1[7:0]+sum1[8];

    wire [8:0] sum2=wrap1+data1;
    wire [7:0] wrap2=sum2[7:0]+sum2[8];

    wire [8:0] sum3=wrap2+data2;
    wire [7:0] wrap3=sum3[7:0]+sum3[8];

    wire [8:0] sum4=wrap3+data3;
    wire [7:0] wrap4=sum4[7:0]+sum4[8];

    // Invert the final sum
    assign checksum=~wrap4;

endmodule
