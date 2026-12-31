`timescale 1ns / 1ps
//---------------------------------------------------------------------
// exp_engine : exp(-u) for u in [0, 8] Q4.12 -> Q1.15
//---------------------------------------------------------------------
module exp_engine (
    input  wire [15:0] u,
    output wire [15:0] exp_u
);
    function [15:0] exp_lut;
        input [6:0] i;
        begin
            case (i)
                7'd0 : exp_lut=16'd32767; 7'd1 : exp_lut=16'd28918;
                7'd2 : exp_lut=16'd25520; 7'd3 : exp_lut=16'd22521;
                7'd4 : exp_lut=16'd19875; 7'd5 : exp_lut=16'd17539;
                7'd6 : exp_lut=16'd15479; 7'd7 : exp_lut=16'd13660;
                7'd8 : exp_lut=16'd12056; 7'd9 : exp_lut=16'd10639;
                7'd10: exp_lut=16'd9390;  7'd11: exp_lut=16'd8286;
                7'd12: exp_lut=16'd7312;  7'd13: exp_lut=16'd6452;
                7'd14: exp_lut=16'd5695;  7'd15: exp_lut=16'd5025;
                7'd16: exp_lut=16'd4435;  7'd17: exp_lut=16'd3914;
                7'd18: exp_lut=16'd3454;  7'd19: exp_lut=16'd3049;
                7'd20: exp_lut=16'd2690;  7'd21: exp_lut=16'd2374;
                7'd22: exp_lut=16'd2095;  7'd23: exp_lut=16'd1849;
                7'd24: exp_lut=16'd1632;  7'd25: exp_lut=16'd1440;
                7'd26: exp_lut=16'd1271;  7'd27: exp_lut=16'd1121;
                7'd28: exp_lut=16'd990;   7'd29: exp_lut=16'd873;
                7'd30: exp_lut=16'd771;   7'd31: exp_lut=16'd680;
                7'd32: exp_lut=16'd600;   7'd33: exp_lut=16'd530;
                7'd34: exp_lut=16'd467;   7'd35: exp_lut=16'd413;
                7'd36: exp_lut=16'd364;   7'd37: exp_lut=16'd321;
                7'd38: exp_lut=16'd284;   7'd39: exp_lut=16'd250;
                7'd40: exp_lut=16'd221;   7'd41: exp_lut=16'd195;
                7'd42: exp_lut=16'd172;   7'd43: exp_lut=16'd152;
                7'd44: exp_lut=16'd134;   7'd45: exp_lut=16'd118;
                7'd46: exp_lut=16'd104;   7'd47: exp_lut=16'd92;
                7'd48: exp_lut=16'd81;    7'd49: exp_lut=16'd72;
                7'd50: exp_lut=16'd63;    7'd51: exp_lut=16'd56;
                7'd52: exp_lut=16'd49;    7'd53: exp_lut=16'd44;
                7'd54: exp_lut=16'd38;    7'd55: exp_lut=16'd34;
                7'd56: exp_lut=16'd30;    7'd57: exp_lut=16'd26;
                7'd58: exp_lut=16'd23;    7'd59: exp_lut=16'd21;
                7'd60: exp_lut=16'd18;    7'd61: exp_lut=16'd16;
                7'd62: exp_lut=16'd14;    7'd63: exp_lut=16'd12;
                7'd64: exp_lut=16'd11;
                default: exp_lut=16'd0;
            endcase
        end
    endfunction

    wire [15:0] u_c  = (u > 16'd32767) ? 16'd32767 : u;
    wire [6:0]  addr = u_c[15:9];
    wire [8:0]  frac = u_c[8:0];
    wire [15:0] lo   = exp_lut(addr);
    wire [15:0] hi   = exp_lut(addr + 7'd1);
    wire [24:0] ip   = (lo - hi) * frac;
    assign exp_u = lo - ip[24:9];
endmodule
