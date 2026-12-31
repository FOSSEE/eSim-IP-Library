// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design internal header
// See Vgray_to_binary.h for the primary calling header

#ifndef VERILATED_VGRAY_TO_BINARY___024ROOT_H_
#define VERILATED_VGRAY_TO_BINARY___024ROOT_H_  // guard

#include "verilated.h"


class Vgray_to_binary__Syms;

class alignas(VL_CACHE_LINE_BYTES) Vgray_to_binary___024root final {
  public:

    // DESIGN SPECIFIC STATE
    VL_IN8(G,7,0);
    VL_OUT8(B,7,0);
    CData/*0:0*/ __VstlFirstIteration;
    CData/*0:0*/ __VstlPhaseResult;
    CData/*7:0*/ __Vtrigprevexpr___TOP__G__0;
    CData/*0:0*/ __VicoDidInit;
    CData/*0:0*/ __VicoPhaseResult;
    VlUnpacked<QData/*63:0*/, 1> __VstlTriggered;
    VlUnpacked<QData/*63:0*/, 2> __VicoTriggered;

    // INTERNAL VARIABLES
    Vgray_to_binary__Syms* vlSymsp;
    const char* vlNamep;

    // CONSTRUCTORS
    Vgray_to_binary___024root(Vgray_to_binary__Syms* symsp, const char* namep);
    ~Vgray_to_binary___024root();
    VL_UNCOPYABLE(Vgray_to_binary___024root);

    // INTERNAL METHODS
    void __Vconfigure(bool first);
};


#endif  // guard
