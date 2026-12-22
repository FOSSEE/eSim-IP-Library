// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design internal header
// See Vextension_unit.h for the primary calling header

#ifndef VERILATED_VEXTENSION_UNIT___024ROOT_H_
#define VERILATED_VEXTENSION_UNIT___024ROOT_H_  // guard

#include "verilated.h"


class Vextension_unit__Syms;

class alignas(VL_CACHE_LINE_BYTES) Vextension_unit___024root final {
  public:

    // DESIGN SPECIFIC STATE
    VL_IN8(data_in,3,0);
    VL_IN8(mode,0,0);
    VL_OUT8(data_out,7,0);
    CData/*0:0*/ __VstlFirstIteration;
    CData/*0:0*/ __VstlPhaseResult;
    CData/*3:0*/ __Vtrigprevexpr___TOP__data_in__0;
    CData/*0:0*/ __Vtrigprevexpr___TOP__mode__0;
    CData/*0:0*/ __VicoDidInit;
    CData/*0:0*/ __VicoPhaseResult;
    VlUnpacked<QData/*63:0*/, 1> __VstlTriggered;
    VlUnpacked<QData/*63:0*/, 2> __VicoTriggered;

    // INTERNAL VARIABLES
    Vextension_unit__Syms* vlSymsp;
    const char* vlNamep;

    // CONSTRUCTORS
    Vextension_unit___024root(Vextension_unit__Syms* symsp, const char* namep);
    ~Vextension_unit___024root();
    VL_UNCOPYABLE(Vextension_unit___024root);

    // INTERNAL METHODS
    void __Vconfigure(bool first);
};


#endif  // guard
