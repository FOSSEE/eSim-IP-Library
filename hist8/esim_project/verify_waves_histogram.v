module readout_mux #(
    parameter WIDTH = 16
) (
    input  [2:0]       rd_addr,
    input  [WIDTH-1:0] count0,
    input  [WIDTH-1:0] count1,
    input  [WIDTH-1:0] count2,
    input  [WIDTH-1:0] count3,
    input  [WIDTH-1:0] count4,
    input  [WIDTH-1:0] count5,
    input  [WIDTH-1:0] count6,
    input  [WIDTH-1:0] count7,
    output reg [WIDTH-1:0] rd_data
);
    always @(*) begin
        case (rd_addr)
            3'd0:    rd_data = count0;
            3'd1:    rd_data = count1;
            3'd2:    rd_data = count2;
            3'd3:    rd_data = count3;
            3'd4:    rd_data = count4;
            3'd5:    rd_data = count5;
            3'd6:    rd_data = count6;
            default: rd_data = count7;
        endcase
    end
endmodule
