// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design implementation internals
// See Vextension_unit.h for the primary calling header

#include "Vextension_unit__pch.h"

bool Vextension_unit___024root___trigger_anySet__ico(const VlUnpacked<QData/*63:0*/, 2> &in) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vextension_unit___024root___trigger_anySet__ico\n"); );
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
VL_ATTR_COLD void Vextension_unit___024root___dump_triggers__ico(const VlUnpacked<QData/*63:0*/, 2> &triggers, const std::string &tag);
#endif  // VL_DEBUG

bool Vextension_unit___024root___eval_phase__ico(Vextension_unit___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vextension_unit___024root___eval_phase__ico\n"); );
    Vextension_unit__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Locals
    CData/*0:0*/ __VicoExecute;
    // Body
    {
        // Inlined CFunc: _eval_triggers_vec__ico
        vlSelfRef.__VicoTriggered[0U] = (QData)((IData)(
                                                        ((((IData)(vlSelfRef.mode) 
                                                           != (IData)(vlSelfRef.__Vtrigprevexpr___TOP__mode__0)) 
                                                          << 1U) 
                                                         | ((IData)(vlSelfRef.data_in) 
                                                            != (IData)(vlSelfRef.__Vtrigprevexpr___TOP__data_in__0)))));
        vlSelfRef.__Vtrigprevexpr___TOP__data_in__0 
            = vlSelfRef.data_in;
        vlSelfRef.__Vtrigprevexpr___TOP__mode__0 = vlSelfRef.mode;
        if (VL_UNLIKELY(((1U & (~ (IData)(vlSelfRef.__VicoDidInit)))))) {
            vlSelfRef.__VicoDidInit = 1U;
            vlSelfRef.__VicoTriggered[0U] = (1ULL | vlSelfRef.__VicoTriggered[0U]);
            vlSelfRef.__VicoTriggered[0U] = (2ULL | vlSelfRef.__VicoTriggered[0U]);
        }
    }
#ifdef VL_DEBUG
    if (VL_UNLIKELY(vlSymsp->_vm_contextp__->debug())) {
        Vextension_unit___024root___dump_triggers__ico(vlSelfRef.__VicoTriggered, "ico"s);
    }
#endif
    __VicoExecute = Vextension_unit___024root___trigger_anySet__ico(vlSelfRef.__VicoTriggered);
    if (__VicoExecute) {
        {
            // Inlined CFunc: _eval_ico
            if ((3ULL & vlSelfRef.__VicoTriggered[0U])) {
                {
                    // Inlined CFunc: _ico_comb__TOP__0
                    vlSelfRef.data_out = ((0x000000f0U 
                                           & (((- (IData)(
                                                          (1U 
                                                           & ((IData)(vlSelfRef.data_in) 
                                                              >> 3U)))) 
                                               & (- (IData)((IData)(vlSelfRef.mode)))) 
                                              << 4U)) 
                                          | (IData)(vlSelfRef.data_in));
                }
            }
        }
    }
    return (__VicoExecute);
}

void Vextension_unit___024root___eval(Vextension_unit___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vextension_unit___024root___eval\n"); );
    Vextension_unit__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Locals
    IData/*31:0*/ __VicoIterCount;
    // Body
    __VicoIterCount = 0U;
    do {
        if (VL_UNLIKELY(((0x00002710U < __VicoIterCount)))) {
#ifdef VL_DEBUG
            Vextension_unit___024root___dump_triggers__ico(vlSelfRef.__VicoTriggered, "ico"s);
#endif
            VL_FATAL_MT("extension_unit.v", 3, "", "DIDNOTCONVERGE: Input combinational region did not converge after '--converge-limit' of 10000 tries");
        }
        __VicoIterCount = ((IData)(1U) + __VicoIterCount);
        vlSelfRef.__VicoPhaseResult = Vextension_unit___024root___eval_phase__ico(vlSelf);
    } while (vlSelfRef.__VicoPhaseResult);
}

#ifdef VL_DEBUG
void Vextension_unit___024root___eval_debug_assertions(Vextension_unit___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vextension_unit___024root___eval_debug_assertions\n"); );
    Vextension_unit__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Body
    if (VL_UNLIKELY(((vlSelfRef.data_in & 0xf0U)))) {
        Verilated::overWidthError("data_in");
    }
    if (VL_UNLIKELY(((vlSelfRef.mode & 0xfeU)))) {
        Verilated::overWidthError("mode");
    }
}
#endif  // VL_DEBUG
