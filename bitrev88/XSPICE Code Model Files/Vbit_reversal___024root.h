// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design internal header
// See Vbit_reversal.h for the primary calling header

#ifndef VERILATED_VBIT_REVERSAL___024ROOT_H_
#define VERILATED_VBIT_REVERSAL___024ROOT_H_  // guard

#include "verilated.h"


class Vbit_reversal__Syms;

class alignas(VL_CACHE_LINE_BYTES) Vbit_reversal___024root final {
  public:

    // DESIGN SPECIFIC STATE
    VL_IN8(A,7,0);
    VL_OUT8(Y,7,0);
    CData/*0:0*/ __VstlFirstIteration;
    CData/*0:0*/ __VstlPhaseResult;
    CData/*7:0*/ __Vtrigprevexpr___TOP__A__0;
    CData/*0:0*/ __VicoDidInit;
    CData/*0:0*/ __VicoPhaseResult;
    VlUnpacked<QData/*63:0*/, 1> __VstlTriggered;
    VlUnpacked<QData/*63:0*/, 2> __VicoTriggered;

    // INTERNAL VARIABLES
    Vbit_reversal__Syms* vlSymsp;
    const char* vlNamep;

    // CONSTRUCTORS
    Vbit_reversal___024root(Vbit_reversal__Syms* symsp, const char* namep);
    ~Vbit_reversal___024root();
    VL_UNCOPYABLE(Vbit_reversal___024root);

    // INTERNAL METHODS
    void __Vconfigure(bool first);
};


#endif  // guard
