// --- speck32_64.v ---
`timescale 1ns/1ps

module speck32_64 (
    input wire clk,
    input wire rst_n,
    input wire start,

    input wire [31:0] plaintext,
    input wire [63:0] key,

    output reg [31:0] ciphertext,
    output reg busy,
    output reg done
);

    // Internal registers
    reg [15:0] x, y;
    reg [15:0] k;

    reg [15:0] l0, l1, l2;

    reg [4:0] round_count;

    reg [15:0] x_next;
    reg [15:0] y_next;

    reg [15:0] l_new;
    reg [15:0] k_new;

    // Rotate Right by 7 bits
    function [15:0] ror7;
        input [15:0] a;
        begin
            ror7 = {a[6:0], a[15:7]};
        end
    endfunction

    // Rotate Left by 2 bits
    function [15:0] rol2;
        input [15:0] a;
        begin
            rol2 = {a[13:0], a[15:14]};
        end
    endfunction

    // Main encryption process
    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            x <= 16'd0;
            y <= 16'd0;

            k <= 16'd0;

            l0 <= 16'd0;
            l1 <= 16'd0;
            l2 <= 16'd0;

            ciphertext <= 32'd0;

            round_count <= 5'd0;

            busy <= 1'b0;
            done <= 1'b0;

        end

        else begin

            done <= 1'b0;

            // Start encryption
            if (start && !busy) begin

                // Correct plaintext word ordering
                x <= plaintext[31:16];
                y <= plaintext[15:0];

                // Initial key configuration
                k <= key[15:0];

                l0 <= key[31:16];
                l1 <= key[47:32];
                l2 <= key[63:48];

                round_count <= 5'd0;

                busy <= 1'b1;

            end

            // Encryption rounds
            else if (busy) begin

                // SPECK round function
                x_next = (ror7(x) + y) ^ k;

                y_next = rol2(y) ^ x_next;

                // Key schedule
                l_new = (ror7(l0) + k) ^ round_count;

                k_new = rol2(k) ^ l_new;

                // Update data
                x <= x_next;
                y <= y_next;

                // Update key words
                l0 <= l1;
                l1 <= l2;
                l2 <= l_new;

                k <= k_new;

                // Round counter
                if (round_count == 5'd21) begin

                    ciphertext <= {x_next, y_next};

                    busy <= 1'b0;
                    done <= 1'b1;

                    round_count <= 5'd0;

                end

                else begin

                    round_count <= round_count + 1'b1;

                end

            end

        end

    end

endmodule
