`timescale 1ns/1ps
`include "kyber_ntt_pkg.vh"

module kyber_twiddle_rom (
    input  wire [6:0]  addr,
    output reg  [11:0] dout
);
    always @(*) begin
        case (addr)
            7'd0:   dout = 12'd2285;  7'd1:   dout = 12'd2571;
            7'd2:   dout = 12'd2970;  7'd3:   dout = 12'd1812;
            7'd4:   dout = 12'd1493;  7'd5:   dout = 12'd1422;
            7'd6:   dout = 12'd287;   7'd7:   dout = 12'd202;
            7'd8:   dout = 12'd3158;  7'd9:   dout = 12'd622;
            7'd10:  dout = 12'd1577;  7'd11:  dout = 12'd182;
            7'd12:  dout = 12'd962;   7'd13:  dout = 12'd2127;
            7'd14:  dout = 12'd1855;  7'd15:  dout = 12'd1468;
            7'd16:  dout = 12'd573;   7'd17:  dout = 12'd2004;
            7'd18:  dout = 12'd264;   7'd19:  dout = 12'd383;
            7'd20:  dout = 12'd2500;  7'd21:  dout = 12'd1458;
            7'd22:  dout = 12'd1727;  7'd23:  dout = 12'd3199;
            7'd24:  dout = 12'd2648;  7'd25:  dout = 12'd1017;
            7'd26:  dout = 12'd732;   7'd27:  dout = 12'd608;
            7'd28:  dout = 12'd1787;  7'd29:  dout = 12'd411;
            7'd30:  dout = 12'd3124;  7'd31:  dout = 12'd1758;
            7'd32:  dout = 12'd1223;  7'd33:  dout = 12'd652;
            7'd34:  dout = 12'd2777;  7'd35:  dout = 12'd1015;
            7'd36:  dout = 12'd2036;  7'd37:  dout = 12'd1491;
            7'd38:  dout = 12'd3047;  7'd39:  dout = 12'd1785;
            7'd40:  dout = 12'd516;   7'd41:  dout = 12'd3321;
            7'd42:  dout = 12'd3009;  7'd43:  dout = 12'd2663;
            7'd44:  dout = 12'd1711;  7'd45:  dout = 12'd2167;
            7'd46:  dout = 12'd126;   7'd47:  dout = 12'd1469;
            7'd48:  dout = 12'd2476;  7'd49:  dout = 12'd3239;
            7'd50:  dout = 12'd3058;  7'd51:  dout = 12'd830;
            7'd52:  dout = 12'd107;   7'd53:  dout = 12'd1908;
            7'd54:  dout = 12'd3082;  7'd55:  dout = 12'd2378;
            7'd56:  dout = 12'd2931;  7'd57:  dout = 12'd961;
            7'd58:  dout = 12'd1821;  7'd59:  dout = 12'd2604;
            7'd60:  dout = 12'd448;   7'd61:  dout = 12'd2264;
            7'd62:  dout = 12'd677;   7'd63:  dout = 12'd2054;
            7'd64:  dout = 12'd2226;  7'd65:  dout = 12'd430;
            7'd66:  dout = 12'd555;   7'd67:  dout = 12'd843;
            7'd68:  dout = 12'd2078;  7'd69:  dout = 12'd871;
            7'd70:  dout = 12'd1550;  7'd71:  dout = 12'd105;
            7'd72:  dout = 12'd422;   7'd73:  dout = 12'd587;
            7'd74:  dout = 12'd177;   7'd75:  dout = 12'd3094;
            7'd76:  dout = 12'd3038;  7'd77:  dout = 12'd2869;
            7'd78:  dout = 12'd1574;  7'd79:  dout = 12'd1653;
            7'd80:  dout = 12'd3083;  7'd81:  dout = 12'd778;
            7'd82:  dout = 12'd1159;  7'd83:  dout = 12'd3182;
            7'd84:  dout = 12'd2552;  7'd85:  dout = 12'd1483;
            7'd86:  dout = 12'd2727;  7'd87:  dout = 12'd1119;
            7'd88:  dout = 12'd1739;  7'd89:  dout = 12'd644;
            7'd90:  dout = 12'd2457;  7'd91:  dout = 12'd349;
            7'd92:  dout = 12'd418;   7'd93:  dout = 12'd329;
            7'd94:  dout = 12'd3173;  7'd95:  dout = 12'd3254;
            7'd96:  dout = 12'd817;   7'd97:  dout = 12'd1097;
            7'd98:  dout = 12'd603;   7'd99:  dout = 12'd610;
            7'd100: dout = 12'd1322;  7'd101: dout = 12'd2044;
            7'd102: dout = 12'd1864;  7'd103: dout = 12'd384;
            7'd104: dout = 12'd2114;  7'd105: dout = 12'd3193;
            7'd106: dout = 12'd1218;  7'd107: dout = 12'd1994;
            7'd108: dout = 12'd2455;  7'd109: dout = 12'd220;
            7'd110: dout = 12'd2142;  7'd111: dout = 12'd1670;
            7'd112: dout = 12'd2144;  7'd113: dout = 12'd1799;
            7'd114: dout = 12'd2051;  7'd115: dout = 12'd794;
            7'd116: dout = 12'd1819;  7'd117: dout = 12'd2475;
            7'd118: dout = 12'd2459;  7'd119: dout = 12'd478;
            7'd120: dout = 12'd3221;  7'd121: dout = 12'd3021;
            7'd122: dout = 12'd996;   7'd123: dout = 12'd991;
            7'd124: dout = 12'd958;   7'd125: dout = 12'd1869;
            7'd126: dout = 12'd1522;  7'd127: dout = 12'd1628;
            default: dout = 12'd0;
        endcase
    end
endmodule