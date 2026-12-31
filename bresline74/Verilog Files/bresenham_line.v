// ============================================================
// Bresenham's Line Drawing Algorithm - Hardware Implementation
// NgVeri / eSim Compatible Version
// ============================================================
// COORD_WIDTH fixed to 10 (supports 0..1023 resolution).
// All widths are hard-coded to avoid parameterised expressions
// that NgVeri/Verilator cannot evaluate during model creation.
//
// Signed arithmetic replaced with explicit two's-complement
// subtraction and MSB-based sign detection.
// ============================================================

module bresenham_line (
    input  wire        clk,
    input  wire        rst,

    // Input endpoints (10-bit each)
    input  wire [9:0]  x0,
    input  wire [9:0]  y0,
    input  wire [9:0]  x1,
    input  wire [9:0]  y1,
    input  wire        start,

    // Output pixel
    output reg  [9:0]  pixel_x,
    output reg  [9:0]  pixel_y,
    output reg         pixel_valid,
    output reg         done
);

    // ----------------------------------------------------------------
    // SW = 12 bits  (10 + 2 guard bits for sign + overflow)
    // ----------------------------------------------------------------

    // FSM states
    localparam IDLE   = 2'd0;
    localparam INIT   = 2'd1;
    localparam DRAW   = 2'd2;
    localparam FINISH = 2'd3;

    reg [1:0] state;

    // Working registers (12-bit two's-complement)
    reg [11:0] cx, cy, ex;
    reg [11:0] dx, dy;
    reg [11:0] err;
    reg        sx, sy;    // step sign: 0 = increment, 1 = decrement
    reg        steep;

    // ----------------------------------------------------------------
    // Zero-extend inputs to 12 bits
    // ----------------------------------------------------------------
    wire [11:0] x0e = {2'b00, x0};
    wire [11:0] y0e = {2'b00, y0};
    wire [11:0] x1e = {2'b00, x1};
    wire [11:0] y1e = {2'b00, y1};

    // ----------------------------------------------------------------
    // Raw deltas (12-bit two's-complement subtraction)
    // ----------------------------------------------------------------
    wire [11:0] raw_dx = x1e - x0e;
    wire [11:0] raw_dy = y1e - y0e;

    // Sign is MSB of 12-bit result
    wire        sign_dx = raw_dx[11];
    wire        sign_dy = raw_dy[11];

    // Absolute values
    wire [11:0] abs_dx = sign_dx ? (~raw_dx + 1'b1) : raw_dx;
    wire [11:0] abs_dy = sign_dy ? (~raw_dy + 1'b1) : raw_dy;

    // Steep flag: |dy| > |dx|
    wire        steep_w = (abs_dy > abs_dx);

    // ----------------------------------------------------------------
    // FSM
    // ----------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state       <= IDLE;
            pixel_valid <= 1'b0;
            done        <= 1'b0;
            pixel_x     <= 10'd0;
            pixel_y     <= 10'd0;
            cx  <= 12'd0;  cy  <= 12'd0;  ex  <= 12'd0;
            dx  <= 12'd0;  dy  <= 12'd0;  err <= 12'd0;
            sx  <= 1'b0;   sy  <= 1'b0;   steep <= 1'b0;
        end else begin
            pixel_valid <= 1'b0;
            done        <= 1'b0;

            case (state)

                // ------------------------------------------------
                IDLE: begin
                    if (start)
                        state <= INIT;
                end

                // ------------------------------------------------
                // Pre-compute Bresenham variables (1 cycle)
                // ------------------------------------------------
                INIT: begin
                    steep <= steep_w;

                    if (steep_w) begin
                        // Swap axes: primary = Y, secondary = X
                        cx  <= y0e;
                        cy  <= x0e;
                        ex  <= y1e;
                        dx  <= abs_dy;
                        dy  <= abs_dx;
                        sx  <= sign_dy;
                        sy  <= sign_dx;
                        // err = 2*abs_dx - abs_dy
                        err <= (abs_dx << 1) - abs_dy;
                    end else begin
                        // Normal: primary = X, secondary = Y
                        cx  <= x0e;
                        cy  <= y0e;
                        ex  <= x1e;
                        dx  <= abs_dx;
                        dy  <= abs_dy;
                        sx  <= sign_dx;
                        sy  <= sign_dy;
                        // err = 2*abs_dy - abs_dx
                        err <= (abs_dy << 1) - abs_dx;
                    end

                    state <= DRAW;
                end

                // ------------------------------------------------
                // Output one pixel per clock, then step
                // ------------------------------------------------
                DRAW: begin
                    pixel_valid <= 1'b1;

                    // Un-swap axes for output if steep
                    if (steep) begin
                        pixel_x <= cy[9:0];
                        pixel_y <= cx[9:0];
                    end else begin
                        pixel_x <= cx[9:0];
                        pixel_y <= cy[9:0];
                    end

                    if (cx == ex) begin
                        // Last pixel reached
                        state <= FINISH;
                    end else begin
                        // Step primary axis
                        if (sx)
                            cx <= cx - 1'b1;
                        else
                            cx <= cx + 1'b1;

                        // err is 12-bit two's-complement; negative when MSB=1
                        if (err[11] == 1'b0) begin
                            // err >= 0: step secondary axis
                            if (sy)
                                cy <= cy - 1'b1;
                            else
                                cy <= cy + 1'b1;
                            // err += 2*(dy - dx)
                            err <= err + ((dy - dx) << 1);
                        end else begin
                            // err < 0
                            // err += 2*dy
                            err <= err + (dy << 1);
                        end
                    end
                end

                // ------------------------------------------------
                FINISH: begin
                    done  <= 1'b1;
                    state <= IDLE;
                end

                default: state <= IDLE;

            endcase
        end
    end

endmodule
