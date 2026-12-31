// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design implementation internals
// See Vleading_zero_detector.h for the primary calling header

#include "Vleading_zero_detector__pch.h"

bool Vleading_zero_detector___024root___trigger_anySet__ico(const VlUnpacked<QData/*63:0*/, 2> &in) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vleading_zero_detector___024root___trigger_anySet__ico\n"); );
    // Locals
    IData/*31:0*/ n;
    // Body
    n = 0U;
    do {
        if (in[n]) {
            return (1U);
        }
        n = ((IData)(1U) + n);
    } while ((2U > n));
    return (0U);
}

#ifdef VL_DEBUG
VL_ATTR_COLD void Vleading_zero_detector___024root___dump_triggers__ico(const VlUnpacked<QData/*63:0*/, 2> &triggers, const std::string &tag);
#endif  // VL_DEBUG
extern const VlUnpacked<CData/*3:0*/, 256> Vleading_zero_detector__ConstPool__TABLE_h817036d4_0;
extern const VlUnpacked<CData/*0:0*/, 256> Vleading_zero_detector__ConstPool__TABLE_h3b57699f_0;

bool Vleading_zero_detector___024root___eval_phase__ico(Vleading_zero_detector___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vleading_zero_detector___024root___eval_phase__ico\n"); );
    Vleading_zero_detector__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Locals
    CData/*0:0*/ __VicoExecute;
    // Body
    {
        // Inlined CFunc: _eval_triggers_vec__ico
        vlSelfRef.__VicoTriggered[0U] = (QData)((IData)(
                                                        ((IData)(vlSelfRef.A) 
                                                         != (IData)(vlSelfRef.__Vtrigprevexpr___TOP__A__0))));
        vlSelfRef.__Vtrigprevexpr___TOP__A__0 = vlSelfRef.A;
        if (VL_UNLIKELY(((1U & (~ (IData)(vlSelfRef.__VicoDidInit)))))) {
            vlSelfRef.__VicoDidInit = 1U;
            vlSelfRef.__VicoTriggered[0U] = (1ULL | vlSelfRef.__VicoTriggered[0U]);
        }
    }
#ifdef VL_DEBUG
    if (VL_UNLIKELY(vlSymsp->_vm_contextp__->debug())) {
        Vleading_zero_detector___024root___dump_triggers__ico(vlSelfRef.__VicoTriggered, "ico"s);
    }
#endif
    __VicoExecute = Vleading_zero_detector___024root___trigger_anySet__ico(vlSelfRef.__VicoTriggered);
    if (__VicoExecute) {
        {
            // Inlined CFunc: _eval_ico
            if ((1ULL & vlSelfRef.__VicoTriggered[0U])) {
                {
                    // Inlined CFunc: _ico_sequent__TOP__0
                    vlSelfRef.count = Vleading_zero_detector__ConstPool__TABLE_h817036d4_0
                        [vlSelfRef.A];
                    vlSelfRef.valid = Vleading_zero_detector__ConstPool__TABLE_h3b57699f_0
                        [vlSelfRef.A];
                }
            }
        }
    }
    return (__VicoExecute);
}

void Vleading_zero_detector___024root___eval(Vleading_zero_detector___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vleading_zero_detector___024root___eval\n"); );
    Vleading_zero_detector__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Locals
    IData/*31:0*/ __VicoIterCount;
    // Body
    __VicoIterCount = 0U;
    do {
        if (VL_UNLIKELY(((0x00002710U < __VicoIterCount)))) {
#ifdef VL_DEBUG
            Vleading_zero_detector___024root___dump_triggers__ico(vlSelfRef.__VicoTriggered, "ico"s);
#endif
            VL_FATAL_MT("leading_zero_detector.v", 3, "", "DIDNOTCONVERGE: Input combinational region did not converge after '--converge-limit' of 10000 tries");
        }
        __VicoIterCount = ((IData)(1U) + __VicoIterCount);
        vlSelfRef.__VicoPhaseResult = Vleading_zero_detector___024root___eval_phase__ico(vlSelf);
    } while (vlSelfRef.__VicoPhaseResult);
}

#ifdef VL_DEBUG
void Vleading_zero_detector___024root___eval_debug_assertions(Vleading_zero_detector___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vleading_zero_detector___024root___eval_debug_assertions\n"); );
    Vleading_zero_detector__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
}
#endif  // VL_DEBUG
