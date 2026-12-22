// --- cla_8bit.v ---

module cla_8bit (
    input  wire [7:0] A,
    input  wire [7:0] B,
    input  wire       Cin,
    output wire [7:0] SUM,
    output wire       Cout
);

    wire [7:0] P, G;
    wire [8:0] C;

    wire [1:0] PG, GG;
    wire C4;

    // Bit-level propagate and generate
    assign P = A ^ B;
    assign G = A & B;

    assign C[0] = Cin;

    // Lower group: bits 0 to 3
    assign GG[0] = G[3] |
                   (P[3] & G[2]) |
                   (P[3] & P[2] & G[1]) |
                   (P[3] & P[2] & P[1] & G[0]);

    assign PG[0] = P[3] & P[2] & P[1] & P[0];

    assign C4 = GG[0] | (PG[0] & Cin);
    assign C[4] = C4;

    // Individual carries inside the lower group
    assign C[1] = G[0] | (P[0] & C[0]);
    assign C[2] = G[1] | (P[1] & C[1]);
    assign C[3] = G[2] | (P[2] & C[2]);

    // Upper group: bits 4 to 7
    assign GG[1] = G[7] |
                   (P[7] & G[6]) |
                   (P[7] & P[6] & G[5]) |
                   (P[7] & P[6] & P[5] & G[4]);

    assign PG[1] = P[7] & P[6] & P[5] & P[4];

    // Individual carries inside the upper group
    assign C[5] = G[4] | (P[4] & C[4]);
    assign C[6] = G[5] | (P[5] & C[5]);
    assign C[7] = G[6] | (P[6] & C[6]);

    // Final carry-out from the upper group
    assign C[8] = GG[1] | (PG[1] & C[4]);

    // Sum bits
    assign SUM = P ^ C[7:0];
    assign Cout = C[8];

endmodule


