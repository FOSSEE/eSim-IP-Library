// --- alpha_beta_tracker.v ---
module alpha_beta_tracker (
    input clk,
    input rst,
    input valid_in,

    input signed [15:0] measurement,

    output reg valid_out,
    output reg signed [15:0] position_est,
    output reg signed [15:0] velocity_est
);

    reg initialized;

    // Extended precision intermediate signals
    wire signed [17:0] predicted_position;
    wire signed [17:0] prediction_error;

    wire signed [17:0] corrected_position;
    wire signed [17:0] corrected_velocity;

    // Position prediction
    assign predicted_position =
        {{2{position_est[15]}}, position_est} +
        {{2{velocity_est[15]}}, velocity_est};

    // Prediction error
    assign prediction_error =
        {{2{measurement[15]}}, measurement} -
        predicted_position;

    // Alpha correction: alpha = 1/2
    assign corrected_position =
        predicted_position + (prediction_error >>> 1);

    // Beta correction: beta = 1/4
    assign corrected_velocity =
        {{2{velocity_est[15]}}, velocity_est} +
        (prediction_error >>> 2);

    // Sequential tracking logic
    always @(posedge clk) begin

        if (rst) begin

            position_est <= 16'sd0;
            velocity_est <= 16'sd0;
            valid_out <= 1'b0;
            initialized <= 1'b0;

        end

        else begin

            valid_out <= 1'b0;

            if (valid_in) begin

                if (!initialized) begin

                    // Initialize using first measurement
                    position_est <= measurement;
                    velocity_est <= 16'sd0;

                    initialized <= 1'b1;
                    valid_out <= 1'b1;

                end

                else begin

                    // Update position estimate
                    position_est <= corrected_position[15:0];

                    // Update velocity estimate
                    velocity_est <= corrected_velocity[15:0];

                    valid_out <= 1'b1;

                end

            end

        end

    end

endmodule
