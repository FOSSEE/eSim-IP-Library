// --- von_neumann_extractor.v ---
// ============================================================================
// Module Name:  von_neumann_extractor
// Description:  Von Neumann Debiasing / Post-Processing Extractor for True
//               Random Number Generators (TRNG).
//
// Algorithm (John von Neumann, 1951):
//   Processes non-overlapping pairs of consecutive raw entropy bits (b0, b1):
//     - 2'b01  -> Output 1'b0 (assert rnd_valid_out = 1)
//     - 2'b10  -> Output 1'b1 (assert rnd_valid_out = 1)
//     - 2'b00  -> Discard both (rnd_valid_out = 0)
//     - 2'b11  -> Discard both (rnd_valid_out = 0)
//
// Mathematical Proof of Uniformity:
//   If raw bit probability is biased: P(1) = p, P(0) = (1 - p)
//   Then for independent consecutive bits:
//     P(01) = (1 - p) * p
//     P(10) = p * (1 - p)
//   Because P(01) == P(10), conditioning on an output being generated gives:
//     P(out = 0) = P(out = 1) = 0.50 (Exact 50/50 uniform distribution)
// ============================================================================

`timescale 1ns / 1ps

module von_neumann_extractor (
    input  wire clk,
    input  wire rst_n,
    input  wire raw_bit_in,
    input  wire raw_valid_in,
    output reg  rnd_bit_out,
    output reg  rnd_valid_out
);

    // 2-State FSM definition for pair extraction
    localparam STATE_FIRST_BIT  = 1'b0; // Wait and register the 1st bit of the pair
    localparam STATE_SECOND_BIT = 1'b1; // Sample the 2nd bit, compare & produce output

    reg state;
    reg first_bit_reg;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state         <= STATE_FIRST_BIT;
            first_bit_reg <= 1'b0;
            rnd_bit_out   <= 1'b0;
            rnd_valid_out <= 1'b0;
        end else begin
            // Default valid output to 0 (generates 1-cycle strobe when a bit is ready)
            rnd_valid_out <= 1'b0;

            if (raw_valid_in) begin
                case (state)
                    STATE_FIRST_BIT: begin
                        // Latch the first bit of the non-overlapping pair
                        first_bit_reg <= raw_bit_in;
                        state         <= STATE_SECOND_BIT;
                    end

                    STATE_SECOND_BIT: begin
                        // Check if bits in the pair are complementary
                        if (first_bit_reg != raw_bit_in) begin
                            // '01' produces 0, '10' produces 1
                            rnd_bit_out   <= first_bit_reg;
                            rnd_valid_out <= 1'b1;
                        end
                        // If '00' or '11', both bits are discarded (rnd_valid_out stays 0)

                        // Loop back to capture the first bit of the next pair
                        state <= STATE_FIRST_BIT;
                    end

                    default: begin
                        state <= STATE_FIRST_BIT;
                    end
                endcase
            end
        end
    end

endmodule

