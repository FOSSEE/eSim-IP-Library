// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design internal header
// See Vleading_zero_detector.h for the primary calling header

#ifndef VERILATED_VLEADING_ZERO_DETECTOR___024ROOT_H_
#define VERILATED_VLEADING_ZERO_DETECTOR___024ROOT_H_  // guard

#include "verilated.h"


class Vleading_zero_detector__Syms;

class alignas(VL_CACHE_LINE_BYTES) Vleading_zero_detector___024root final {
  public:

    // DESIGN SPECIFIC STATE
    VL_IN8(A,7,0);
    VL_OUT8(count,3,0);
    VL_OUT8(valid,0,0);
    CData/*0:0*/ __VstlFirstIteration;
    CData/*0:0*/ __VstlPhaseResult;
    CData/*7:0*/ __Vtrigprevexpr___TOP__A__0;
    CData/*0:0*/ __VicoDidInit;
    CData/*0:0*/ __VicoPhaseResult;
    VlUnpacked<QData/*63:0*/, 1> __VstlTriggered;
    VlUnpacked<QData/*63:0*/, 2> __VicoTriggered;

    // INTERNAL VARIABLES
    Vleading_zero_detector__Syms* vlSymsp;
    const char* vlNamep;

    // CONSTRUCTORS
    Vleading_zero_detector___024root(Vleading_zero_detector__Syms* symsp, const char* namep);
    ~Vleading_zero_detector___024root();
    VL_UNCOPYABLE(Vleading_zero_detector___024root);

    // INTERNAL METHODS
    void __Vconfigure(bool first);
};


#endif  // guard
