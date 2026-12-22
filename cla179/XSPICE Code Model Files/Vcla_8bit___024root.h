// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design internal header
// See Vcla_8bit.h for the primary calling header

#ifndef VERILATED_VCLA_8BIT___024ROOT_H_
#define VERILATED_VCLA_8BIT___024ROOT_H_  // guard

#include "verilated.h"


class Vcla_8bit__Syms;

class alignas(VL_CACHE_LINE_BYTES) Vcla_8bit___024root final {
  public:

    // DESIGN SPECIFIC STATE
    VL_IN8(A,7,0);
    VL_IN8(B,7,0);
    VL_IN8(Cin,0,0);
    VL_OUT8(SUM,7,0);
    VL_OUT8(Cout,0,0);
    CData/*7:0*/ cla_8bit__DOT__P;
    CData/*7:0*/ cla_8bit__DOT__G;
    CData/*0:0*/ __VstlFirstIteration;
    CData/*0:0*/ __VstlPhaseResult;
    CData/*7:0*/ __Vtrigprevexpr___TOP__A__0;
    CData/*7:0*/ __Vtrigprevexpr___TOP__B__0;
    CData/*0:0*/ __Vtrigprevexpr___TOP__Cin__0;
    CData/*0:0*/ __VicoDidInit;
    CData/*0:0*/ __VicoPhaseResult;
    VlUnpacked<QData/*63:0*/, 1> __VstlTriggered;
    VlUnpacked<QData/*63:0*/, 2> __VicoTriggered;

    // INTERNAL VARIABLES
    Vcla_8bit__Syms* vlSymsp;
    const char* vlNamep;

    // CONSTRUCTORS
    Vcla_8bit___024root(Vcla_8bit__Syms* symsp, const char* namep);
    ~Vcla_8bit___024root();
    VL_UNCOPYABLE(Vcla_8bit___024root);

    // INTERNAL METHODS
    void __Vconfigure(bool first);
};


#endif  // guard
