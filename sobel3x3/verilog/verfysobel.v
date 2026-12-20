`timescale 1ns/1ps
module tb_sobel_small;

    reg        clk;
    reg        rst;
    reg        pixel_valid;
    reg  [3:0] pixel_in;
    wire       out_valid;
    wire [3:0] mag;
    wire       edge_out;

    reg [3:0] img [0:15];   // one 4x4 frame
    integer k;

    // Design under test
    sobel_small uut (
        .clk(clk),
        .rst(rst),
        .pixel_valid(pixel_valid),
        .pixel_in(pixel_in),
        .out_valid(out_valid),
        .mag(mag),
        .edge_out(edge_out)
    );

    // Clock: 10 ns period
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Send the 16 pixels of img[] as one frame
    task send_frame;
        begin
            for (k = 0; k < 16; k = k + 1) begin
                @(negedge clk);
                pixel_valid = 1'b1;
                pixel_in    = img[k];
            end
            @(negedge clk);
            pixel_valid = 1'b0;
            pixel_in    = 4'd0;
            repeat (4) @(negedge clk);   // let the last results come out
        end
    endtask

    // Print every result
    always @(posedge clk)
        if (out_valid)
            $display("t=%0t  mag=%0d  edge_out=%b", $time, mag, edge_out);

    initial begin
        $dumpfile("tb_sobel_small.vcd");
        $dumpvars(0, tb_sobel_small);

        rst = 1'b1; pixel_valid = 1'b0; pixel_in = 4'd0;
        repeat (3) @(negedge clk);
        rst = 1'b0;
        @(negedge clk);

        // Frame 1: vertical edge (dark left, bright right) -> strong edge
        $display("--- Frame 1: vertical edge ---");
        img[0]=0;  img[1]=0;  img[2]=15; img[3]=15;
        img[4]=0;  img[5]=0;  img[6]=15; img[7]=15;
        img[8]=0;  img[9]=0;  img[10]=15; img[11]=15;
        img[12]=0; img[13]=0; img[14]=15; img[15]=15;
        send_frame;

        // Frame 2: flat image -> no edge
        $display("--- Frame 2: flat image ---");
        for (k = 0; k < 16; k = k + 1) img[k] = 4'd5;
        send_frame;

        // Frame 3: horizontal edge (dark top, bright bottom) -> strong edge
        $display("--- Frame 3: horizontal edge ---");
        img[0]=0;   img[1]=0;   img[2]=0;   img[3]=0;
        img[4]=0;   img[5]=0;   img[6]=0;   img[7]=0;
        img[8]=15;  img[9]=15;  img[10]=15; img[11]=15;
        img[12]=15; img[13]=15; img[14]=15; img[15]=15;
        send_frame;

        // Frame 4: gentle gradient -> weak edge
        $display("--- Frame 4: gentle gradient ---");
        for (k = 0; k < 16; k = k + 1) img[k] = k[3:0] >> 2;
        send_frame;

        $display("--- Simulation finished ---");
        $finish;
    end

endmodule
