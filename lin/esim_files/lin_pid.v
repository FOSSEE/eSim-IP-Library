`timescale 1ns / 1ps

module lin_pid (
    input wire [5:0] id,
    output wire [7:0] pid
);

    // P0 = ID0 ^ ID1 ^ ID2 ^ ID4
    wire p0=id[0]^id[1]^id[2]^id[4];

    // P1 = ~(ID1 ^ ID3 ^ ID4 ^ ID5)
    wire p1=~(id[1]^id[3]^id[4]^id[5]);

    // PID = {P1, P0, ID[5:0]}
    assign pid={p1, p0, id};

endmodule
