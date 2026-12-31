module posit16_decode (
    input  wire [15:0]       p_in,
    output reg               zero,
    output reg               nar,
    output reg               sign,
    output reg signed [8:0]  scale,
    output reg  [23:0]       sig
);
    reg [14:0] mag;
    reg [3:0] term_pos;
    reg [3:0] i;
    reg found;
    reg first;
    reg signed [7:0] regime;
    reg [1:0]  exp_f;
    reg [12:0] frac_13;
    reg [14:0] payload;

    always @(*) begin
        mag  = p_in[14:0];
        sign = p_in[15];
        zero = (p_in == 16'h0000);
        nar  = (p_in == 16'h8000);
        scale = 9'sd0;
        sig   = 24'd0;
        regime = 8'sd0;
        exp_f  = 2'b0;
        frac_13 = 13'b0;

        if (!zero && !nar) begin
            first    = mag[14];
            found    = 1'b0;
            term_pos = 4'd14;
            for (i = 0; i < 15; i = i + 1) begin
                if (!found && (mag[14 - i] != first)) begin
                    term_pos = i;
                    found    = 1'b1;
                end
            end

            if (first == 1'b1) regime = term_pos - 1;
            else               regime = -term_pos;

            case (term_pos)
                4'd0:  payload = {mag[13:0], 1'b0};
                4'd1:  payload = {mag[12:0], 2'b0};
                4'd2:  payload = {mag[11:0], 3'b0};
                4'd3:  payload = {mag[10:0], 4'b0};
                4'd4:  payload = {mag[9:0],  5'b0};
                4'd5:  payload = {mag[8:0],  6'b0};
                4'd6:  payload = {mag[7:0],  7'b0};
                4'd7:  payload = {mag[6:0],  8'b0};
                4'd8:  payload = {mag[5:0],  9'b0};
                4'd9:  payload = {mag[4:0], 10'b0};
                4'd10: payload = {mag[3:0], 11'b0};
                4'd11: payload = {mag[2:0], 12'b0};
                4'd12: payload = {mag[1:0], 13'b0};
                4'd13: payload = {mag[0],   14'b0};
                default: payload = 15'b0;
            endcase

            exp_f   = payload[14:13];
            frac_13 = payload[12:0];

            scale = $signed(regime) * 9'sd4 + $signed({7'b0, exp_f});
            // Significand: implicit 1 at bit 22, fraction in [21:9], zeros in [8:0]
            sig = {1'b0, 1'b1, frac_13, 9'b0};
        end
    end
endmodule