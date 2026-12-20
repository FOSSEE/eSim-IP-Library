module bin_counter #(
    parameter WIDTH = 16
) (
    input                  clk,
    input                  rst_n,
    input                  clear,
    input                  en,
    output reg [WIDTH-1:0] count
);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            count <= {WIDTH{1'b0}};
        else if (clear)
            count <= {WIDTH{1'b0}};
        else if (en && (count != {WIDTH{1'b1}}))
            count <= count + 1'b1;
    end
endmodule
