`ifndef KYBER_NTT_PKG_VH
`define KYBER_NTT_PKG_VH

// ---------- Kyber parameters ----------
`define Q           12'd3329
`define N           256
`define N_LOG2      8
`define N_INV       12'd3303
`define MONT_N_PRIME 16'd3327     // -q^-1 mod 2^16
`define BARRETT_MU  16'd5039      // floor(2^24 / q)
`define INTT_SCALE_F 12'd1441     // mont^2 / 128

// ---------- Montgomery multiply  (a*b*R^-1 mod q) ----------
function [11:0] mont_mul;
    input [11:0] a, b;
    reg [23:0] prod;
    reg [15:0] m;
    reg [27:0] mq;
    reg [28:0] sum;
    reg [12:0] t;
    begin
        prod = a * b;
        m    = prod[15:0] * 16'd3327;
        mq   = m * 28'd3329;
        sum  = {5'b0, prod} + mq;
        t    = sum[28:16];
        if (t >= 13'd3329) t = t - 13'd3329;
        mont_mul = t[11:0];
    end
endfunction

// ---------- Barrett multiply  (a*b mod q) ----------
function [11:0] barrett_mul;
    input [11:0] a, b;
    reg [23:0] p;
    reg [36:0] pmu;
    reg [12:0] q1;
    reg [24:0] q1q, r;
    begin
        p   = a * b;
        pmu = {13'b0, p} * 37'd5039;
        q1  = pmu[36:24];
        q1q = q1 * 25'd3329;
        r   = {1'b0, p} - q1q;
        if (r >= 25'd3329) r = r - 25'd3329;
        barrett_mul = r[11:0];
    end
endfunction

// ---------- modular add/sub  in [0,q) ----------
function [11:0] add_mod;
    input [11:0] a, b;
    reg [12:0] s;
    begin
        s = {1'b0, a} + {1'b0, b};
        add_mod = (s >= 13'd3329) ? (s - 13'd3329) : s[11:0];
    end
endfunction

function [11:0] sub_mod;
    input [11:0] a, b;
    reg [12:0] d;
    begin
        d = {1'b0, a} + 13'd3329 - {1'b0, b};
        sub_mod = (d >= 13'd3329) ? (d - 13'd3329) : d[11:0];
    end
endfunction

`endif