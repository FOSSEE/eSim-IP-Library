`timescale 1ns/1ps
module dsp_posit16_unit_stress_tb;
    reg clk, rst_n, start;
    reg [2:0] op;
    reg [15:0] a, b;
    wire [15:0] y;
    wire cmp_gt, cmp_eq, cmp_lt, zero_out, nar_out, done;

    dsp_posit16_unit dut (
        .clk(clk), .rst_n(rst_n), .start(start), .op(op),
        .a(a), .b(b), .y(y),
        .cmp_gt(cmp_gt), .cmp_eq(cmp_eq), .cmp_lt(cmp_lt),
        .zero_out(zero_out), .nar_out(nar_out), .done(done)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    integer i, errors, timeout;
    // Expected result arrays
    reg [2:0]  ops [0:39];
    reg [15:0] va  [0:39];
    reg [15:0] vb  [0:39];
    reg [15:0] ey  [0:39];
    reg        egt [0:39], eeq [0:39], elt [0:39], ez [0:39], enar [0:39];
    reg [8*40-1:0] label [0:39];

    // ---- POSIT16 es=2 constants ----
    // 0.0=0000, NaR=8000, 0.5=3800, 1.0=4000, 1.5=4400, 2.0=4800
    // -0.5=B800, -1.0=C000
    integer n;
    initial begin
        n = 0;
        // --- Original 10 (regression) ---
        ops[n]=3'b000; va[n]=16'h4000; vb[n]=16'h4000; ey[n]=16'h4800; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=0; label[n]="ADD 1+1"; n=n+1;
        ops[n]=3'b000; va[n]=16'h4000; vb[n]=16'h3800; ey[n]=16'h4400; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=0; label[n]="ADD 1+0.5"; n=n+1;
        ops[n]=3'b001; va[n]=16'h4000; vb[n]=16'h3800; ey[n]=16'h3800; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=0; label[n]="SUB 1-0.5"; n=n+1;
        ops[n]=3'b001; va[n]=16'h4000; vb[n]=16'h4000; ey[n]=16'h0000; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=1; enar[n]=0; label[n]="SUB 1-1=0"; n=n+1;
        ops[n]=3'b010; va[n]=16'h4000; vb[n]=16'h4000; ey[n]=16'h4000; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=0; label[n]="MUL 1*1"; n=n+1;
        ops[n]=3'b010; va[n]=16'h4000; vb[n]=16'h3800; ey[n]=16'h3800; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=0; label[n]="MUL 1*0.5"; n=n+1;
        ops[n]=3'b010; va[n]=16'h4400; vb[n]=16'h4000; ey[n]=16'h4400; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=0; label[n]="MUL 1.5*1"; n=n+1;
        ops[n]=3'b011; va[n]=16'h4000; vb[n]=16'h4800; ey[n]=16'h3800; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=0; label[n]="DIV 1/2"; n=n+1;
        ops[n]=3'b011; va[n]=16'h4400; vb[n]=16'h4000; ey[n]=16'h4400; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=0; label[n]="DIV 1.5/1"; n=n+1;
        ops[n]=3'b100; va[n]=16'h4800; vb[n]=16'h4000; ey[n]=16'h0000; egt[n]=1; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=0; label[n]="CMP 2>1"; n=n+1;

        // --- New: comparator eq / lt ---
        ops[n]=3'b100; va[n]=16'h4000; vb[n]=16'h4000; ey[n]=16'h0000; egt[n]=0; eeq[n]=1; elt[n]=0; ez[n]=0; enar[n]=0; label[n]="CMP 1==1"; n=n+1;
        ops[n]=3'b100; va[n]=16'h3800; vb[n]=16'h4000; ey[n]=16'h0000; egt[n]=0; eeq[n]=0; elt[n]=1; ez[n]=0; enar[n]=0; label[n]="CMP 0.5<1"; n=n+1;
        ops[n]=3'b100; va[n]=16'h4000; vb[n]=16'h3800; ey[n]=16'h0000; egt[n]=1; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=0; label[n]="CMP 1>0.5"; n=n+1;

        // --- New: negative operands ---
        ops[n]=3'b000; va[n]=16'hC000; vb[n]=16'h4000; ey[n]=16'h0000; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=1; enar[n]=0; label[n]="ADD -1+1=0"; n=n+1;
        ops[n]=3'b010; va[n]=16'hC000; vb[n]=16'h4000; ey[n]=16'hC000; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=0; label[n]="MUL -1*1=-1"; n=n+1;
        ops[n]=3'b100; va[n]=16'hC000; vb[n]=16'h4000; ey[n]=16'h0000; egt[n]=0; eeq[n]=0; elt[n]=1; ez[n]=0; enar[n]=0; label[n]="CMP -1<1"; n=n+1;

        // --- New: zero operands ---
        ops[n]=3'b000; va[n]=16'h0000; vb[n]=16'h4000; ey[n]=16'h4000; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=0; label[n]="ADD 0+1"; n=n+1;
        ops[n]=3'b010; va[n]=16'h0000; vb[n]=16'h4000; ey[n]=16'h0000; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=0; label[n]="MUL 0*1"; n=n+1;
        ops[n]=3'b100; va[n]=16'h0000; vb[n]=16'h0000; ey[n]=16'h0000; egt[n]=0; eeq[n]=1; elt[n]=0; ez[n]=0; enar[n]=0; label[n]="CMP 0==0"; n=n+1;
        ops[n]=3'b100; va[n]=16'h0000; vb[n]=16'h4000; ey[n]=16'h0000; egt[n]=0; eeq[n]=0; elt[n]=1; ez[n]=0; enar[n]=0; label[n]="CMP 0<1"; n=n+1;

        // --- New: NaR propagation ---
        ops[n]=3'b000; va[n]=16'h8000; vb[n]=16'h4000; ey[n]=16'h8000; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=1; label[n]="ADD NaR+1"; n=n+1;
        ops[n]=3'b010; va[n]=16'h4000; vb[n]=16'h8000; ey[n]=16'h8000; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=1; label[n]="MUL 1*NaR"; n=n+1;
        ops[n]=3'b100; va[n]=16'h8000; vb[n]=16'h4000; ey[n]=16'h0000; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=1; label[n]="CMP NaR?1"; n=n+1;
        ops[n]=3'b011; va[n]=16'h8000; vb[n]=16'h4000; ey[n]=16'h8000; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=1; label[n]="DIV NaR/1"; n=n+1;

        // --- New: divide by zero (report claims NaR) ---
        ops[n]=3'b011; va[n]=16'h4000; vb[n]=16'h0000; ey[n]=16'h8000; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=1; label[n]="DIV 1/0"; n=n+1;

        // --- New: flag clear between ops (CMP gt then ADD) ---
        ops[n]=3'b100; va[n]=16'h4800; vb[n]=16'h4000; ey[n]=16'h0000; egt[n]=1; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=0; label[n]="CMP 2>1 (pre)"; n=n+1;
        ops[n]=3'b000; va[n]=16'h4000; vb[n]=16'h4000; ey[n]=16'h4800; egt[n]=0; eeq[n]=0; elt[n]=0; ez[n]=0; enar[n]=0; label[n]="ADD 1+1 (gt must clear)"; n=n+1;
    end

    // ---- Driver ----
    initial begin
        errors = 0;
        rst_n = 0; start = 0; op = 0; a = 0; b = 0;
        repeat(3) @(posedge clk);
        rst_n = 1;
        @(posedge clk);

        for (i = 0; i < n; i = i + 1) begin
            @(negedge clk);
            a = va[i]; b = vb[i]; op = ops[i]; start = 1;
            @(negedge clk);
            start = 0;

            timeout = 0;
            while (!done && timeout < 200) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            if (!done) begin
                $display("FAIL %0d [%0s]: timeout (no done)", i, label[i]);
                errors = errors + 1;
            end else begin
                @(posedge clk); // let y settle
                if (y !== ey[i] || cmp_gt !== egt[i] || cmp_eq !== eeq[i] ||
                    cmp_lt !== elt[i] || nar_out !== enar[i]) begin
                    $display("FAIL %0d [%0s]: a=%h b=%h op=%b -> y=%h (exp %h) gt=%b/%b eq=%b/%b lt=%b/%b nar=%b/%b",
                             i, label[i], va[i], vb[i], ops[i],
                             y, ey[i], cmp_gt, egt[i], cmp_eq, eeq[i],
                             cmp_lt, elt[i], nar_out, enar[i]);
                    errors = errors + 1;
                end else begin
                    $display("PASS %0d [%0s]: y=%h gt=%b eq=%b lt=%b zero=%b nar=%b",
                             i, label[i], y, cmp_gt, cmp_eq, cmp_lt, zero_out, nar_out);
                end
            end
            @(posedge clk);
        end

        // --- Reset-during-divide test ---
        $display("-- reset during divide --");
        @(negedge clk);
        a = 16'h4400; b = 16'h4000; op = 3'b011; start = 1;
        @(negedge clk);
        start = 0;
        repeat(5) @(posedge clk);
        rst_n = 0;
        repeat(2) @(posedge clk);
        if (y !== 16'h0000 || done !== 1'b0) begin
            $display("FAIL reset-during-divide: y=%h done=%b", y, done);
            errors = errors + 1;
        end else
            $display("PASS reset-during-divide: FSM returned to IDLE");
        rst_n = 1;

        $display("==== STRESS SUMMARY: %0d vectors, %0d errors ====", n, errors);
        $finish;
    end

    initial begin
        #500000;
        $display("TIMEOUT");
        $finish;
    end
endmodule