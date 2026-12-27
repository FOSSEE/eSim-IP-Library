`timescale 1ns / 1ps
//---------------------------------------------------------------------
// recip_engine : 1/d for d in [1.0, 2.0) Q4.12
//---------------------------------------------------------------------
module recip_engine (
    input  wire [15:0] d,
    output wire [15:0] inv_d
);
    function [15:0] recip_lut;
        input [6:0] i;
        begin
            case (i)
                7'd0 : recip_lut=16'd4096; 7'd1 : recip_lut=16'd4033;
                7'd2 : recip_lut=16'd3972; 7'd3 : recip_lut=16'd3913;
                7'd4 : recip_lut=16'd3855; 7'd5 : recip_lut=16'd3799;
                7'd6 : recip_lut=16'd3745; 7'd7 : recip_lut=16'd3692;
                7'd8 : recip_lut=16'd3641; 7'd9 : recip_lut=16'd3591;
                7'd10: recip_lut=16'd3543; 7'd11: recip_lut=16'd3495;
                7'd12: recip_lut=16'd3449; 7'd13: recip_lut=16'd3405;
                7'd14: recip_lut=16'd3361; 7'd15: recip_lut=16'd3318;
                7'd16: recip_lut=16'd3277; 7'd17: recip_lut=16'd3236;
                7'd18: recip_lut=16'd3197; 7'd19: recip_lut=16'd3158;
                7'd20: recip_lut=16'd3121; 7'd21: recip_lut=16'd3084;
                7'd22: recip_lut=16'd3048; 7'd23: recip_lut=16'd3013;
                7'd24: recip_lut=16'd2979; 7'd25: recip_lut=16'd2946;
                7'd26: recip_lut=16'd2913; 7'd27: recip_lut=16'd2881;
                7'd28: recip_lut=16'd2849; 7'd29: recip_lut=16'd2819;
                7'd30: recip_lut=16'd2788; 7'd31: recip_lut=16'd2759;
                7'd32: recip_lut=16'd2731; 7'd33: recip_lut=16'd2703;
                7'd34: recip_lut=16'd2675; 7'd35: recip_lut=16'd2648;
                7'd36: recip_lut=16'd2621; 7'd37: recip_lut=16'd2596;
                7'd38: recip_lut=16'd2570; 7'd39: recip_lut=16'd2545;
                7'd40: recip_lut=16'd2521; 7'd41: recip_lut=16'd2497;
                7'd42: recip_lut=16'd2473; 7'd43: recip_lut=16'd2450;
                7'd44: recip_lut=16'd2427; 7'd45: recip_lut=16'd2405;
                7'd46: recip_lut=16'd2383; 7'd47: recip_lut=16'd2362;
                7'd48: recip_lut=16'd2341; 7'd49: recip_lut=16'd2320;
                7'd50: recip_lut=16'd2300; 7'd51: recip_lut=16'd2279;
                7'd52: recip_lut=16'd2260; 7'd53: recip_lut=16'd2240;
                7'd54: recip_lut=16'd2221; 7'd55: recip_lut=16'd2203;
                7'd56: recip_lut=16'd2185; 7'd57: recip_lut=16'd2166;
                7'd58: recip_lut=16'd2149; 7'd59: recip_lut=16'd2131;
                7'd60: recip_lut=16'd2114; 7'd61: recip_lut=16'd2097;
                7'd62: recip_lut=16'd2080; 7'd63: recip_lut=16'd2063;
                7'd64: recip_lut=16'd2048;
                default: recip_lut=16'd0;
            endcase
        end
    endfunction

    wire [15:0] d_c   = (d > 16'd8191) ? 16'd8191 : d;
    wire [15:0] d_off = d_c - 16'd4096;
    wire [6:0]  addr  = d_off[11:6];
    wire [5:0]  frac  = d_off[5:0];
    wire [15:0] lo    = recip_lut(addr);
    wire [15:0] hi    = recip_lut(addr + 7'd1);
    wire [22:0] ip    = (lo - hi) * frac;
    assign inv_d = lo - ip[22:6];
endmodule
