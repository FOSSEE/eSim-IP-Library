// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design internal header
// See Vcsa.h for the primary calling header

#ifndef VERILATED_VCSA___024ROOT_H_
#define VERILATED_VCSA___024ROOT_H_  // guard

#include "verilated.h"


class Vcsa__Syms;

class alignas(VL_CACHE_LINE_BYTES) Vcsa___024root final {
  public:

    // DESIGN SPECIFIC STATE
    VL_IN8(A,7,0);
    VL_IN8(B,7,0);
    VL_IN8(C,7,0);
    VL_OUT8(SUM,7,0);
    VL_OUT8(CARRY,7,0);
    CData/*0:0*/ __VstlFirstIteration;
    CData/*0:0*/ __VstlPhaseResult;
    CData/*7:0*/ __Vtrigprevexpr___TOP__A__0;
    CData/*7:0*/ __Vtrigprevexpr___TOP__B__0;
    CData/*7:0*/ __Vtrigprevexpr___TOP__C__0;
    CData/*0:0*/ __VicoDidInit;
    CData/*0:0*/ __VicoPhaseResult;
    VlUnpacked<QData/*63:0*/, 1> __VstlTriggered;
    VlUnpacked<QData/*63:0*/, 2> __VicoTriggered;

    // INTERNAL VARIABLES
    Vcsa__Syms* vlSymsp;
    const char* vlNamep;

    // CONSTRUCTORS
    Vcsa___024root(Vcsa__Syms* symsp, const char* namep);
    ~Vcsa___024root();
    VL_UNCOPYABLE(Vcsa___024root);

    // INTERNAL METHODS
    void __Vconfigure(bool first);
};


#endif  // guard
