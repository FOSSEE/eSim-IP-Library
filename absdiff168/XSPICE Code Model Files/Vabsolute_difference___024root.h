// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design internal header
// See Vabsolute_difference.h for the primary calling header

#ifndef VERILATED_VABSOLUTE_DIFFERENCE___024ROOT_H_
#define VERILATED_VABSOLUTE_DIFFERENCE___024ROOT_H_  // guard

#include "verilated.h"


class Vabsolute_difference__Syms;

class alignas(VL_CACHE_LINE_BYTES) Vabsolute_difference___024root final {
  public:

    // DESIGN SPECIFIC STATE
    VL_IN8(A,7,0);
    VL_IN8(B,7,0);
    VL_OUT8(DIFF,7,0);
    CData/*0:0*/ __VstlFirstIteration;
    CData/*0:0*/ __VstlPhaseResult;
    CData/*7:0*/ __Vtrigprevexpr___TOP__A__0;
    CData/*7:0*/ __Vtrigprevexpr___TOP__B__0;
    CData/*0:0*/ __VicoDidInit;
    CData/*0:0*/ __VicoPhaseResult;
    VlUnpacked<QData/*63:0*/, 1> __VstlTriggered;
    VlUnpacked<QData/*63:0*/, 2> __VicoTriggered;

    // INTERNAL VARIABLES
    Vabsolute_difference__Syms* vlSymsp;
    const char* vlNamep;

    // CONSTRUCTORS
    Vabsolute_difference___024root(Vabsolute_difference__Syms* symsp, const char* namep);
    ~Vabsolute_difference___024root();
    VL_UNCOPYABLE(Vabsolute_difference___024root);

    // INTERNAL METHODS
    void __Vconfigure(bool first);
};


#endif  // guard
