// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design internal header
// See Vhamming_distance.h for the primary calling header

#ifndef VERILATED_VHAMMING_DISTANCE___024ROOT_H_
#define VERILATED_VHAMMING_DISTANCE___024ROOT_H_  // guard

#include "verilated.h"


class Vhamming_distance__Syms;

class alignas(VL_CACHE_LINE_BYTES) Vhamming_distance___024root final {
  public:

    // DESIGN SPECIFIC STATE
    VL_IN8(A,7,0);
    VL_IN8(B,7,0);
    VL_OUT8(HD,3,0);
    CData/*0:0*/ __VstlFirstIteration;
    CData/*0:0*/ __VstlPhaseResult;
    CData/*7:0*/ __Vtrigprevexpr___TOP__A__0;
    CData/*7:0*/ __Vtrigprevexpr___TOP__B__0;
    CData/*0:0*/ __VicoDidInit;
    CData/*0:0*/ __VicoPhaseResult;
    VlUnpacked<QData/*63:0*/, 1> __VstlTriggered;
    VlUnpacked<QData/*63:0*/, 2> __VicoTriggered;

    // INTERNAL VARIABLES
    Vhamming_distance__Syms* vlSymsp;
    const char* vlNamep;

    // CONSTRUCTORS
    Vhamming_distance___024root(Vhamming_distance__Syms* symsp, const char* namep);
    ~Vhamming_distance___024root();
    VL_UNCOPYABLE(Vhamming_distance___024root);

    // INTERNAL METHODS
    void __Vconfigure(bool first);
};


#endif  // guard
