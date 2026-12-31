// Programmable pulse-train burst detector (top-level RTL for eSim/NgVeri).
//
// Timeout Boundary Behavior (preventing off-by-one errors):
//   - Cycle 0: First rising_edge in IDLE enters ACTIVE with pulse_count = 1
//              and gap_counter = 0.
//   - Cycles 1 .. (MAX_GAP_CYCLES - 1): Each cycle with rising_edge == 0
//              increments gap_counter from 0 up to (MAX_GAP_CYCLES - 1).
//   - Cycle MAX_GAP_CYCLES (timeout boundary, gap_counter == MAX_GAP_CYCLES - 1):
//       * If rising_edge == 1 arrives on this cycle (inter-edge gap equals
//         MAX_GAP_CYCLES cycles), priority is given to rising_edge: the burst
//         is extended, pulse_count increments (or saturates), and gap_counter
//         resets to 0.
//       * If rising_edge == 0 on this cycle, MAX_GAP_CYCLES consecutive cycles
//         have elapsed with no rising edge: the burst closes to IDLE, asserting
//         1-cycle burst_done (and 1-cycle burst_detected if pulse_count >=
//         MIN_PULSES) while latching burst_pulse_count and burst_overflow.
module burst_detector #(
    parameter MIN_PULSES=4,
    parameter MAX_GAP_CYCLES=8,
    parameter COUNTER_WIDTH=8,
    parameter GAP_COUNTER_WIDTH=16
) (
    input wire clk,
    input wire reset_n,
    input wire pulse_in,
    output wire busy,
    output reg burst_done,
    output reg burst_detected,
    output reg [7:0] burst_pulse_count, // Literal [7:0] for eSim NgVeri port parser; internal counter uses COUNTER_WIDTH.
    output reg burst_overflow
);

    localparam IDLE=1'b0;
    localparam ACTIVE=1'b1;

    localparam [COUNTER_WIDTH-1:0] PULSE_ZERO={COUNTER_WIDTH{1'b0}};
    localparam [COUNTER_WIDTH-1:0] PULSE_ONE=1;
    localparam [COUNTER_WIDTH-1:0] MAX_PULSE_COUNT={COUNTER_WIDTH{1'b1}};
    localparam [GAP_COUNTER_WIDTH-1:0] GAP_ZERO={GAP_COUNTER_WIDTH{1'b0}};
    localparam [GAP_COUNTER_WIDTH-1:0] GAP_ONE=1;
    localparam [GAP_COUNTER_WIDTH-1:0] GAP_TIMEOUT_VAL=(MAX_GAP_CYCLES>0)?(MAX_GAP_CYCLES-1):0;

    wire pulse_sync;
    wire rising_edge;
    reg state;
    reg [COUNTER_WIDTH-1:0] pulse_count;
    reg [GAP_COUNTER_WIDTH-1:0] gap_counter;
    reg overflow_flag;

    pulse_synchronizer u_pulse_synchronizer (
        .clk(clk),
        .reset_n(reset_n),
        .pulse_in(pulse_in),
        .pulse_sync(pulse_sync)
    );

    rising_edge_detector u_rising_edge_detector (
        .clk(clk),
        .reset_n(reset_n),
        .signal_in(pulse_sync),
        .rising_edge(rising_edge)
    );

    assign busy=(state==ACTIVE);

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            state<=IDLE;
            pulse_count<=PULSE_ZERO;
            gap_counter<=GAP_ZERO;
            overflow_flag<=1'b0;
            burst_done<=1'b0;
            burst_detected<=1'b0;
            burst_pulse_count<=8'd0;
            burst_overflow<=1'b0;
        end else begin
            // Default one-clock-cycle notification strobes to LOW.
            burst_done<=1'b0;
            burst_detected<=1'b0;

            case (state)
                IDLE: begin
                    if (rising_edge) begin
                        state<=ACTIVE;
                        pulse_count<=PULSE_ONE;
                        gap_counter<=GAP_ZERO;
                        overflow_flag<=1'b0;
                    end
                end

                ACTIVE: begin
                    if (rising_edge) begin
                        // Give priority to incoming edge even on timeout boundary.
                        gap_counter<=GAP_ZERO;
                        if (pulse_count==MAX_PULSE_COUNT) begin
                            pulse_count<=MAX_PULSE_COUNT;
                            overflow_flag<=1'b1;
                        end else begin
                            pulse_count<=pulse_count+PULSE_ONE;
                        end
                    end else if (gap_counter>=GAP_TIMEOUT_VAL) begin
                        // Gap timeout reached after MAX_GAP_CYCLES idle cycles.
                        state<=IDLE;
                        burst_done<=1'b1;
                        burst_detected<=(pulse_count>=MIN_PULSES);
                        burst_pulse_count<=pulse_count;
                        burst_overflow<=overflow_flag;
                        pulse_count<=PULSE_ZERO;
                        gap_counter<=GAP_ZERO;
                        overflow_flag<=1'b0;
                    end else begin
                        gap_counter<=gap_counter+GAP_ONE;
                    end
                end

                default: begin
                    state<=IDLE;
                    pulse_count<=PULSE_ZERO;
                    gap_counter<=GAP_ZERO;
                    overflow_flag<=1'b0;
                end
            endcase
        end
    end

endmodule
