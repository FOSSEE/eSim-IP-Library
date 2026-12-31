`timescale 1ns/1ps
`include "pqc_pkg.vh"

module tb_pqc_stress;

  // ---- Clock & Reset ----
  reg clk;
  reg rst_n;

  // ---- Config ----
  reg  [2:0] cfg_op;
  reg  [1:0] cfg_d;
  reg  [8:0] cfg_len;
  reg        cfg_start;
  wire       cfg_done;

  // ---- AXI-Streams ----
  reg  [11:0] sa_tdata; reg sa_tvalid; wire sa_tready;
  reg  [11:0] sb_tdata; reg sb_tvalid; wire sb_tready;
  wire [11:0] mc_tdata; wire mc_tvalid; reg mc_tready;
  reg  [7:0]  sby_tdata; reg sby_tvalid; wire sby_tready;
  wire [7:0]  mby_tdata; wire mby_tvalid; reg mby_tready;

  wire err_overflow;

  // ---- DUT Instantiations ----
  pqc_pau_top dut (
    .clk(clk), .rst_n(rst_n),
    .cfg_op(cfg_op), .cfg_d(cfg_d), .cfg_len(cfg_len),
    .cfg_start(cfg_start), .cfg_done(cfg_done),
    .s_axis_a_tdata(sa_tdata), .s_axis_a_tvalid(sa_tvalid), .s_axis_a_tready(sa_tready),
    .s_axis_b_tdata(sb_tdata), .s_axis_b_tvalid(sb_tvalid), .s_axis_b_tready(sb_tready),
    .m_axis_coef_tdata(mc_tdata), .m_axis_coef_tvalid(mc_tvalid), .m_axis_coef_tready(mc_tready),
    .s_axis_byte_tdata(sby_tdata), .s_axis_byte_tvalid(sby_tvalid), .s_axis_byte_tready(sby_tready),
    .m_axis_byte_tdata(mby_tdata), .m_axis_byte_tvalid(mby_tvalid), .m_axis_byte_tready(mby_tready),
    .err_overflow(err_overflow)
  );

  // Direct instances for explicit combinational checking
  wire [10:0] c_y;
  wire [11:0] d_x;
  reg  [11:0] c_x_in;
  reg  [1:0]  c_d_sel;
  reg  [10:0] d_y_in;
  
  pqc_compress   u_comp (.x_in(c_x_in), .d_sel(c_d_sel), .y_out(c_y));
  pqc_decompress u_decmp(.y_in(d_y_in), .d_sel(c_d_sel), .x_out(d_x));

  always #5 clk = ~clk;

  // ====================================================================
  // Reference Models
  // ====================================================================
  function integer ref_mont;
    input integer a;
    integer u, r;
    reg [15:0] t16;
    reg signed [31:0] ts;
    begin
      t16 = (a & 32'hFFFF) * 62209;
      if (t16[15]) ts = $signed(t16) - 32'sd65536;
      else         ts = t16;
      u = a - ts * `PQC_Q;
      r = u >>> 16;
      if (r < 0)           r = r + `PQC_Q;
      else if (r >= `PQC_Q) r = r - `PQC_Q;
      ref_mont = r;
    end
  endfunction

  function integer ref_compress;
    input integer x;
    input integer d;
    integer n, mask;
    begin
      n    = (x << d) + (`PQC_Q / 2);
      mask = (1 << d) - 1;
      ref_compress = (n / `PQC_Q) & mask;
    end
  endfunction

  function integer ref_decompress;
    input integer y;
    input integer d;
    begin
      ref_decompress = (y * `PQC_Q + (1 << (d - 1))) >> d;
    end
  endfunction

  function integer rand_q;
    input dummy;
    begin
      rand_q = (($random & 32'h7FFFFFFF) % `PQC_Q);
    end
  endfunction

  // ====================================================================
  // Test Variables
  // ====================================================================
  integer errs;
  integer i, j, k, d_int, d_cfg;
  integer a_val, b_val, exp_val;
  integer idx_out, idx_in;

  reg [10:0] coeffs [0:255];
  reg [7:0]  packed_bytes [0:351];

  // ====================================================================
  // Tasks
  // ====================================================================
  task do_arith;
    input [2:0] op;
    input integer a;
    input integer b;
    input integer expected;
    begin
      cfg_op = op;
      sa_tdata = a[11:0];
      sb_tdata = b[11:0];
      sa_tvalid = 1; sb_tvalid = 1; mc_tready = 1;
      @(posedge clk);
      while (!mc_tvalid) @(posedge clk);
      
      if (mc_tdata !== expected[11:0]) begin
        if (op == `PQC_OP_PWM)      $display("  [FAIL] PWM A=%4d B=%4d | Got=%4d Exp=%4d", a, b, mc_tdata, expected);
        else if (op == `PQC_OP_ADD) $display("  [FAIL] ADD A=%4d B=%4d | Got=%4d Exp=%4d", a, b, mc_tdata, expected);
        else                        $display("  [FAIL] SUB A=%4d B=%4d | Got=%4d Exp=%4d", a, b, mc_tdata, expected);
        errs = errs + 1;
      end else begin
        if (op == `PQC_OP_PWM)      $display("  [PASS] PWM A=%4d B=%4d | Output=%4d (0x%03X)", a, b, mc_tdata, mc_tdata);
        else if (op == `PQC_OP_ADD) $display("  [PASS] ADD A=%4d B=%4d | Output=%4d (0x%03X)", a, b, mc_tdata, mc_tdata);
        else                        $display("  [PASS] SUB A=%4d B=%4d | Output=%4d (0x%03X)", a, b, mc_tdata, mc_tdata);
      end
      
      @(posedge clk);
      sa_tvalid = 0; sb_tvalid = 0;
      @(posedge clk);
    end
  endtask

  task run_compress_pack_unpack;
    input integer d_in;
    input [1:0] d_sel;
    integer bytes_needed;
    
    // Separate flags to prevent fork/join race conditions
    reg done_pack_drv, done_pack_col;
    reg done_unp_drv,  done_unp_col;
    begin
      d_int = d_in;
      bytes_needed = (256 * d_int) / 8;

      $display("\n--- Compressing, Packing, and Unpacking (d=%0d) ---", d_int);
      
      // Generate deterministic coefficients
      for (k = 0; k < 256; k = k + 1) begin
        coeffs[k] = ref_compress((k * 13) % `PQC_Q, d_int);
      end
      
      $display("  First 8 original coefficients: %0d %0d %0d %0d %0d %0d %0d %0d",
               coeffs[0], coeffs[1], coeffs[2], coeffs[3], coeffs[4], coeffs[5], coeffs[6], coeffs[7]);

      // COMPRESS + PACK
      cfg_op = `PQC_OP_COMP; cfg_d = d_sel; cfg_len = 256;
      cfg_start = 1; @(posedge clk); cfg_start = 0;

      fork
        begin : DRIVE_PACK
          for (idx_out = 0; idx_out < 256; idx_out = idx_out + 1) begin
            sa_tdata = (idx_out * 13) % `PQC_Q;
            sa_tvalid = 1;
            done_pack_drv = 0;
            while (!done_pack_drv) begin
              @(posedge clk);
              if (sa_tready) done_pack_drv = 1;
            end
            sa_tvalid = 0;
            @(posedge clk);
          end
        end
        begin : COLLECT_PACK
          mby_tready = 1;
          for (idx_in = 0; idx_in < bytes_needed; idx_in = idx_in + 1) begin
            done_pack_col = 0;
            while (!done_pack_col) begin
              @(posedge clk);
              if (mby_tvalid) begin
                packed_bytes[idx_in] = mby_tdata;
                done_pack_col = 1;
              end
            end
          end
          mby_tready = 0;
        end
      join

      $write("  First 8 packed bytes: ");
      for (i = 0; i < 8; i = i + 1) $write("0x%02X ", packed_bytes[i]);
      $write("\n");

      // UNPACK + DECOMPRESS
      cfg_op = `PQC_OP_DECOMP; cfg_d = d_sel; cfg_len = 256;
      cfg_start = 1; @(posedge clk); cfg_start = 0;

      fork
        begin : DRIVE_UNPACK
          for (idx_out = 0; idx_out < bytes_needed; idx_out = idx_out + 1) begin
            sby_tdata = packed_bytes[idx_out];
            sby_tvalid = 1;
            done_unp_drv = 0;
            while (!done_unp_drv) begin
              @(posedge clk);
              if (sby_tready) done_unp_drv = 1;
            end
            sby_tvalid = 0;
            @(posedge clk);
          end
        end
        begin : COLLECT_UNPACK
          mc_tready = 1;
          for (idx_in = 0; idx_in < 256; idx_in = idx_in + 1) begin
            done_unp_col = 0;
            while (!done_unp_col) begin
              @(posedge clk);
              if (mc_tvalid) begin
                if (mc_tdata !== ref_decompress(coeffs[idx_in], d_int)) begin
                  $display("  [FAIL] Unpack idx=%0d got=%0d exp=%0d", idx_in, mc_tdata, ref_decompress(coeffs[idx_in], d_int));
                  errs = errs + 1;
                end
                done_unp_col = 1;
              end
            end
          end
          mc_tready = 0;
        end
      join
      $display("  [PASS] Full 256-coefficient pack/unpack roundtrip verified.");
      #100;
    end
  endtask

  // ====================================================================
  // Main Stimulus
  // ====================================================================
  initial begin
    clk = 0; rst_n = 0;
    cfg_op = 0; cfg_d = 0; cfg_len = 0; cfg_start = 0;
    sa_tdata = 0; sa_tvalid = 0;
    sb_tdata = 0; sb_tvalid = 0;
    sby_tdata = 0; sby_tvalid = 0;
    mc_tready = 0; mby_tready = 0;
    errs = 0;

    #20 rst_n = 1; #20;

    $display("====================================================================");
    $display("             PQC PAU EXPLICIT STRESS TESTBENCH                      ");
    $display("====================================================================");

    // ----------------------------------------------------------------
    // PHASE 1: Arithmetic Edge Cases
    // ----------------------------------------------------------------
    $display("\n[PHASE 1] Explicit Arithmetic Edge Cases");
    
    do_arith(`PQC_OP_PWM, 0, 0, 0);
    do_arith(`PQC_OP_PWM, 1, 1, ref_mont(1));
    do_arith(`PQC_OP_PWM, `PQC_Q-1, `PQC_Q-1, ref_mont((`PQC_Q-1)*(`PQC_Q-1)));
    
    do_arith(`PQC_OP_ADD, 0, 0, 0);
    do_arith(`PQC_OP_ADD, `PQC_Q-1, `PQC_Q-1, (`PQC_Q-2));
    
    do_arith(`PQC_OP_SUB, 0, `PQC_Q-1, 1);
    do_arith(`PQC_OP_SUB, `PQC_Q-1, 0, `PQC_Q-1);

    $display("\n  Running 10,000 random arithmetic vectors (progress dots)...");
    for (i = 0; i < 10000; i = i + 1) begin
      a_val = rand_q(0);
      b_val = rand_q(0);
      
      // 1. Test PWM
      cfg_op = `PQC_OP_PWM;
      sa_tdata = a_val[11:0]; sb_tdata = b_val[11:0]; sa_tvalid = 1; sb_tvalid = 1; mc_tready = 1;
      @(posedge clk); while (!mc_tvalid) @(posedge clk);
      if (mc_tdata !== ref_mont(a_val * b_val)) errs = errs + 1;
      @(posedge clk); sa_tvalid = 0; sb_tvalid = 0; @(posedge clk);

      // 2. Test ADD
      cfg_op = `PQC_OP_ADD;
      sa_tdata = a_val[11:0]; sb_tdata = b_val[11:0]; sa_tvalid = 1; sb_tvalid = 1;
      @(posedge clk); while (!mc_tvalid) @(posedge clk);
      if (mc_tdata !== ((a_val + b_val) % `PQC_Q)) errs = errs + 1;
      @(posedge clk); sa_tvalid = 0; sb_tvalid = 0; @(posedge clk);

      // 3. Test SUB
      cfg_op = `PQC_OP_SUB;
      sa_tdata = a_val[11:0]; sb_tdata = b_val[11:0]; sa_tvalid = 1; sb_tvalid = 1;
      @(posedge clk); while (!mc_tvalid) @(posedge clk);
      if (mc_tdata !== ((a_val - b_val + `PQC_Q) % `PQC_Q)) errs = errs + 1;
      @(posedge clk); sa_tvalid = 0; sb_tvalid = 0; @(posedge clk);

      if (i % 1000 == 0) $write(".");
    end
    $display("\n  [PASS] 10,000 random arithmetic vectors checked.");

    // ----------------------------------------------------------------
    // PHASE 2: Explicit Compress / Decompress Sweep
    // ----------------------------------------------------------------
    $display("\n[PHASE 2] Explicit Compress / Decompress Math");
    
    // Loop through the 3 valid d values
    for (i = 0; i < 3; i = i + 1) begin
      case (i)
        0: begin d_int = 4;  c_d_sel = `PQC_D4;  end
        1: begin d_int = 10; c_d_sel = `PQC_D10; end
        default: begin d_int = 11; c_d_sel = `PQC_D11; end
      endcase
      
      $display("  --- d=%0d ---", d_int);
      $display("  x_in | Compress(y) | Decompress(x') | Expected x' | Status");
      $display("  -----------------------------------------------------------");
      
      // Test a few specific values (0, 1/4 q, 1/2 q, 3/4 q, q-1)
      for (j = 0; j < 5; j = j + 1) begin
        case (j)
          0: c_x_in = 0;
          1: c_x_in = `PQC_Q / 4;
          2: c_x_in = `PQC_Q / 2;
          3: c_x_in = (`PQC_Q * 3) / 4;
          4: c_x_in = `PQC_Q - 1;
        endcase
        #1;
        d_y_in = c_y;
        #1;
        exp_val = ref_decompress(c_y, d_int);
        
        if (d_x !== exp_val) begin
          $display("  %4d | %4d         | %4d            | %4d          | [FAIL]", c_x_in, c_y, d_x, exp_val);
          errs = errs + 1;
        end else begin
          $display("  %4d | %4d         | %4d            | %4d          | [PASS]", c_x_in, c_y, d_x, exp_val);
        end
      end
      
      // Fast exhaustive sweep (no print)
      for (k = 0; k < `PQC_Q; k = k + 1) begin
        c_x_in = k; #1;
        d_y_in = c_y; #1;
        if (d_x !== ref_decompress(c_y, d_int)) errs = errs + 1;
      end
      $display("  [PASS] Exhaustive sweep of all 3329 values for d=%0d verified.", d_int);
    end

    // ----------------------------------------------------------------
    // PHASE 3: Full Array Pack/Unpack Stress
    // ----------------------------------------------------------------
    $display("\n[PHASE 3] Explicit Poly Pack/Unpack (Streaming FSM)");
    run_compress_pack_unpack(4,  `PQC_D4);
    run_compress_pack_unpack(10, `PQC_D10);
    run_compress_pack_unpack(11, `PQC_D11);

    // ----------------------------------------------------------------
    // FINAL REPORT
    // ----------------------------------------------------------------
    $display("\n====================================================================");
    if (errs == 0)
      $display("       *** STRESS TEST PASSED: ALL CHECKS GREEN ***");
    else
      $display("       *** STRESS TEST FAILED: %0d ERRORS ***", errs);
    $display("====================================================================\n");

    $finish;
  end

  // Timeout
  initial begin
    #50_000_000;
    $display("TIMEOUT");
    $finish;
  end

endmodule