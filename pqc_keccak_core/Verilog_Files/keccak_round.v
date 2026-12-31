`timescale 1ns/1ps
// ============================================================================
// keccak_round.v  —  Keccak-f[1600] single round
// Lane (x,y) occupies state bits [64*(5*y+x) +: 64], little-endian.
// ============================================================================
module keccak_round (
    input  wire [1599:0] state_in,
    input  wire [63:0]   round_const,
    output wire [1599:0] state_out
);

    // ---------------- theta ----------------
    wire [63:0] C0, C1, C2, C3, C4;
    wire [63:0] D0, D1, D2, D3, D4;

    assign C0 = state_in[  63:  0] ^ state_in[ 383:320] ^ state_in[ 703:640] ^
            state_in[1023:960] ^ state_in[1343:1280];
    assign C1 = state_in[ 127: 64] ^ state_in[ 447:384] ^ state_in[ 767:704] ^
            state_in[1087:1024] ^ state_in[1407:1344];
    assign C2 = state_in[ 191:128] ^ state_in[ 511:448] ^ state_in[ 831:768] ^
            state_in[1151:1088] ^ state_in[1471:1408];
    assign C3 = state_in[ 255:192] ^ state_in[ 575:512] ^ state_in[ 895:832] ^
            state_in[1215:1152] ^ state_in[1535:1472];
    assign C4 = state_in[ 319:256] ^ state_in[ 639:576] ^ state_in[ 959:896] ^
            state_in[1279:1216] ^ state_in[1599:1536];

    assign D0 = C4 ^ {C1[62:0], C1[63]};
    assign D1 = C0 ^ {C2[62:0], C2[63]};
    assign D2 = C1 ^ {C3[62:0], C3[63]};
    assign D3 = C2 ^ {C4[62:0], C4[63]};
    assign D4 = C3 ^ {C0[62:0], C0[63]};

    wire [1599:0] theta_out;
    assign theta_out[  63:   0] = state_in[  63:   0] ^ D0;
    assign theta_out[ 127:  64] = state_in[ 127:  64] ^ D1;
    assign theta_out[ 191: 128] = state_in[ 191: 128] ^ D2;
    assign theta_out[ 255: 192] = state_in[ 255: 192] ^ D3;
    assign theta_out[ 319: 256] = state_in[ 319: 256] ^ D4;
    assign theta_out[ 383: 320] = state_in[ 383: 320] ^ D0;
    assign theta_out[ 447: 384] = state_in[ 447: 384] ^ D1;
    assign theta_out[ 511: 448] = state_in[ 511: 448] ^ D2;
    assign theta_out[ 575: 512] = state_in[ 575: 512] ^ D3;
    assign theta_out[ 639: 576] = state_in[ 639: 576] ^ D4;
    assign theta_out[ 703: 640] = state_in[ 703: 640] ^ D0;
    assign theta_out[ 767: 704] = state_in[ 767: 704] ^ D1;
    assign theta_out[ 831: 768] = state_in[ 831: 768] ^ D2;
    assign theta_out[ 895: 832] = state_in[ 895: 832] ^ D3;
    assign theta_out[ 959: 896] = state_in[ 959: 896] ^ D4;
    assign theta_out[1023: 960] = state_in[1023: 960] ^ D0;
    assign theta_out[1087:1024] = state_in[1087:1024] ^ D1;
    assign theta_out[1151:1088] = state_in[1151:1088] ^ D2;
    assign theta_out[1215:1152] = state_in[1215:1152] ^ D3;
    assign theta_out[1279:1216] = state_in[1279:1216] ^ D4;
    assign theta_out[1343:1280] = state_in[1343:1280] ^ D0;
    assign theta_out[1407:1344] = state_in[1407:1344] ^ D1;
    assign theta_out[1471:1408] = state_in[1471:1408] ^ D2;
    assign theta_out[1535:1472] = state_in[1535:1472] ^ D3;
    assign theta_out[1599:1536] = state_in[1599:1536] ^ D4;

    // ------------- lane extraction (fixes chained part-selects) -------------
    wire [63:0] T00, T10, T20, T30, T40;
    wire [63:0] T01, T11, T21, T31, T41;
    wire [63:0] T02, T12, T22, T32, T42;
    wire [63:0] T03, T13, T23, T33, T43;
    wire [63:0] T04, T14, T24, T34, T44;

    assign T00 = theta_out[  63:  0];
    assign T10 = theta_out[ 127: 64];
    assign T20 = theta_out[ 191:128];
    assign T30 = theta_out[ 255:192];
    assign T40 = theta_out[ 319:256];
    assign T01 = theta_out[ 383:320];
    assign T11 = theta_out[ 447:384];
    assign T21 = theta_out[ 511:448];
    assign T31 = theta_out[ 575:512];
    assign T41 = theta_out[ 639:576];
    assign T02 = theta_out[ 703:640];
    assign T12 = theta_out[ 767:704];
    assign T22 = theta_out[ 831:768];
    assign T32 = theta_out[ 895:832];
    assign T42 = theta_out[ 959:896];
    assign T03 = theta_out[1023: 960];
    assign T13 = theta_out[1087:1024];
    assign T23 = theta_out[1151:1088];
    assign T33 = theta_out[1215:1152];
    assign T43 = theta_out[1279:1216];
    assign T04 = theta_out[1343:1280];
    assign T14 = theta_out[1407:1344];
    assign T24 = theta_out[1471:1408];
    assign T34 = theta_out[1535:1472];
    assign T44 = theta_out[1599:1536];

    // ---------------- rho + pi ----------------
    // Source (x,y) -> destination (x'=y, y'=(2x+3y) mod 5), rotation rho[x][y]
    wire [63:0] P00, P01, P02, P03, P04;
    wire [63:0] P10, P11, P12, P13, P14;
    wire [63:0] P20, P21, P22, P23, P24;
    wire [63:0] P30, P31, P32, P33, P34;
    wire [63:0] P40, P41, P42, P43, P44;

    // y = 0  (source lanes T00..T40)
    assign P00 = T00;
    assign P02 = {T10[62:0], T10[63]};   // rho 1
    assign P04 = {T20[ 1:0], T20[63: 2]};// rho 62
    assign P01 = {T30[35:0], T30[63:36]};// rho 28
    assign P03 = {T40[36:0], T40[63:37]};// rho 27

    // y = 1  (source lanes T01..T41)
    assign P13 = {T01[27:0], T01[63:28]};// rho 36
    assign P10 = {T11[19:0], T11[63:20]};// rho 44
    assign P12 = {T21[57:0], T21[63:58]};// rho 6
    assign P14 = {T31[ 8:0], T31[63: 9]};// rho 55
    assign P11 = {T41[43:0], T41[63:44]};// rho 20

    // y = 2  (source lanes T02..T42)
    assign P21 = {T02[60:0], T02[63:61]};// rho 3
    assign P23 = {T12[53:0], T12[63:54]};// rho 10
    assign P20 = {T22[20:0], T22[63:21]};// rho 43
    assign P22 = {T32[38:0], T32[63:39]};// rho 25
    assign P24 = {T42[24:0], T42[63:25]};// rho 39

    // y = 3  (source lanes T03..T43)
    assign P34 = {T03[22:0], T03[63:23]};// rho 41
    assign P31 = {T13[18:0], T13[63:19]};// rho 45
    assign P33 = {T23[48:0], T23[63:49]};// rho 15
    assign P30 = {T33[42:0], T33[63:43]};// rho 21
    assign P32 = {T43[55:0], T43[63:56]};// rho 8

    // y = 4  (source lanes T04..T44)
    assign P42 = {T04[45:0], T04[63:46]};// rho 18
    assign P44 = {T14[61:0], T14[63:62]};// rho 2
    assign P41 = {T24[ 2:0], T24[63: 3]};// rho 61
    assign P43 = {T34[ 7:0], T34[63: 8]};// rho 56
    assign P40 = {T44[49:0], T44[63:50]};// rho 14

    // ---------------- chi ----------------
    wire [63:0] C00, C01, C02, C03, C04;
    wire [63:0] C10, C11, C12, C13, C14;
    wire [63:0] C20, C21, C22, C23, C24;
    wire [63:0] C30, C31, C32, C33, C34;
    wire [63:0] C40, C41, C42, C43, C44;

    assign C00 = P00 ^ ((~P10) & P20);
    assign C10 = P10 ^ ((~P20) & P30);
    assign C20 = P20 ^ ((~P30) & P40);
    assign C30 = P30 ^ ((~P40) & P00);
    assign C40 = P40 ^ ((~P00) & P10);

    assign C01 = P01 ^ ((~P11) & P21);
    assign C11 = P11 ^ ((~P21) & P31);
    assign C21 = P21 ^ ((~P31) & P41);
    assign C31 = P31 ^ ((~P41) & P01);
    assign C41 = P41 ^ ((~P01) & P11);

    assign C02 = P02 ^ ((~P12) & P22);
    assign C12 = P12 ^ ((~P22) & P32);
    assign C22 = P22 ^ ((~P32) & P42);
    assign C32 = P32 ^ ((~P42) & P02);
    assign C42 = P42 ^ ((~P02) & P12);

    assign C03 = P03 ^ ((~P13) & P23);
    assign C13 = P13 ^ ((~P23) & P33);
    assign C23 = P23 ^ ((~P33) & P43);
    assign C33 = P33 ^ ((~P43) & P03);
    assign C43 = P43 ^ ((~P03) & P13);

    assign C04 = P04 ^ ((~P14) & P24);
    assign C14 = P14 ^ ((~P24) & P34);
    assign C24 = P24 ^ ((~P34) & P44);
    assign C34 = P34 ^ ((~P44) & P04);
    assign C44 = P44 ^ ((~P04) & P14);

    // ---------------- iota ----------------
    assign state_out[  63:   0] = C00 ^ round_const;
    assign state_out[ 127:  64] = C10;
    assign state_out[ 191: 128] = C20;
    assign state_out[ 255: 192] = C30;
    assign state_out[ 319: 256] = C40;
    assign state_out[ 383: 320] = C01;
    assign state_out[ 447: 384] = C11;
    assign state_out[ 511: 448] = C21;
    assign state_out[ 575: 512] = C31;
    assign state_out[ 639: 576] = C41;
    assign state_out[ 703: 640] = C02;
    assign state_out[ 767: 704] = C12;
    assign state_out[ 831: 768] = C22;
    assign state_out[ 895: 832] = C32;
    assign state_out[ 959: 896] = C42;
    assign state_out[1023: 960] = C03;
    assign state_out[1087:1024] = C13;
    assign state_out[1151:1088] = C23;
    assign state_out[1215:1152] = C33;
    assign state_out[1279:1216] = C43;
    assign state_out[1343:1280] = C04;
    assign state_out[1407:1344] = C14;
    assign state_out[1471:1408] = C24;
    assign state_out[1535:1472] = C34;
    assign state_out[1599:1536] = C44;

endmodule