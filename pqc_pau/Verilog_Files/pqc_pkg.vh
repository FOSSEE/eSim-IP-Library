`ifndef PQC_PKG_VH
`define PQC_PKG_VH

// ---- Kyber / ML-KEM (FIPS 203) ----
`define PQC_Q            3329
`define PQC_QINV         62209
`define PQC_MONT_SHIFT   16
`define PQC_BARRETT_V    20159
`define PQC_BARRETT_SH   26
`define PQC_BARRETT_SHIFT 26        // alias, kept for pqc_addsub.v
`define PQC_N            256

// ---- Compression mode select ----
`define PQC_D4    2'd0
`define PQC_D10   2'd1
`define PQC_D11   2'd2

// ---- Arithmetic op-codes ----
`define PQC_OP_ADD     3'd0
`define PQC_OP_SUB     3'd1
`define PQC_OP_PWM     3'd2
`define PQC_OP_COMP    3'd3
`define PQC_OP_DECOMP  3'd4

`endif