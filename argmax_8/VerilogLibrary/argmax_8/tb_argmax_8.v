module argmax_8_tb;

reg [7:0] in0,in1,in2,in3;
reg [7:0] in4,in5,in6,in7;

wire [7:0] max_value;
wire [2:0] max_index;
wire valid;

argmax_8 uut (
    .in0(in0), .in1(in1),
    .in2(in2), .in3(in3),
    .in4(in4), .in5(in5),
    .in6(in6), .in7(in7),
    .max_value(max_value),
    .max_index(max_index),
    .valid(valid)
);

initial begin

    $dumpfile("argmax_8.vcd");
    $dumpvars(0,argmax_8_tb);

    // Test 1
    in0=12; in1=45; in2=23; in3=89;
    in4=34; in5=67; in6=15; in7=56;
    #10;
    $display("Test 1: Max=%d Index=%d",max_value,max_index);

    // Test 2
    in0=99; in1=20; in2=30; in3=40;
    in4=50; in5=60; in6=70; in7=80;
    #10;
    $display("Test 2: Max=%d Index=%d",max_value,max_index);

    // Test 3
    in0=10; in1=20; in2=30; in3=40;
    in4=50; in5=60; in6=70; in7=250;
    #10;
    $display("Test 3: Max=%d Index=%d",max_value,max_index);

    // Test 4
    in0=100; in1=100; in2=50; in3=40;
    in4=30; in5=20; in6=10; in7=5;
    #10;
    $display("Test 4: Max=%d Index=%d",max_value,max_index);

    $finish;

end

endmodule