// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design implementation internals
// See Vabsolute_difference.h for the primary calling header

#include "Vabsolute_difference__pch.h"

VL_ATTR_COLD void Vabsolute_difference___024root___eval_static(Vabsolute_difference___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vabsolute_difference___024root___eval_static\n"); );
    Vabsolute_difference__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Body
    vlSelfRef.__Vtrigprevexpr___TOP__A__0 = vlSelfRef.A;
    vlSelfRef.__Vtrigprevexpr___TOP__B__0 = vlSelfRef.B;
}

VL_ATTR_COLD void Vabsolute_difference___024root___eval_initial(Vabsolute_difference___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vabsolute_difference___024root___eval_initial\n"); );
    Vabsolute_difference__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
}

VL_ATTR_COLD void Vabsolute_difference___024root___eval_final(Vabsolute_difference___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vabsolute_difference___024root___eval_final\n"); );
    Vabsolute_difference__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
}

#ifdef VL_DEBUG
VL_ATTR_COLD void Vabsolute_difference___024root___dump_triggers__stl(const VlUnpacked<QData/*63:0*/, 1> &triggers, const std::string &tag);
#endif  // VL_DEBUG
VL_ATTR_COLD bool Vabsolute_difference___024root___eval_phase__stl(Vabsolute_difference___024root* vlSelf);

VL_ATTR_COLD void Vabsolute_difference___024root___eval_settle(Vabsolute_difference___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vabsolute_difference___024root___eval_settle\n"); );
    Vabsolute_difference__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Locals
    IData/*31:0*/ __VstlIterCount;
    // Body
    __VstlIterCount = 0U;
    vlSelfRef.__VstlFirstIteration = 1U;
    do {
        if (VL_UNLIKELY(((0x00002710U < __VstlIterCount)))) {
#ifdef VL_DEBUG
            Vabsolute_difference___024root___dump_triggers__stl(vlSelfRef.__VstlTriggered, "stl"s);
#endif
            VL_FATAL_MT("absolute_difference.v", 3, "", "DIDNOTCONVERGE: Settle region did not converge after '--converge-limit' of 10000 tries");
        }
        __VstlIterCount = ((IData)(1U) + __VstlIterCount);
        vlSelfRef.__VstlPhaseResult = Vabsolute_difference___024root___eval_phase__stl(vlSelf);
        vlSelfRef.__VstlFirstIteration = 0U;
    } while (vlSelfRef.__VstlPhaseResult);
}

VL_ATTR_COLD bool Vabsolute_difference___024root___trigger_anySet__stl(const VlUnpacked<QData/*63:0*/, 1> &in);

#ifdef VL_DEBUG
VL_ATTR_COLD void Vabsolute_difference___024root___dump_triggers__stl(const VlUnpacked<QData/*63:0*/, 1> &triggers, const std::string &tag) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vabsolute_difference___024root___dump_triggers__stl\n"); );
    // Body
    if ((1U & (~ (IData)(Vabsolute_difference___024root___trigger_anySet__stl(triggers))))) {
        VL_DBG_MSGS("         No '" + tag + "' region triggers active\n");
    }
    if ((1U & (IData)(triggers[0U]))) {
        VL_DBG_MSGS("         '" + tag + "' region trigger index 0 is active: Internal 'stl' trigger - first iteration\n");
    }
}
#endif  // VL_DEBUG

VL_ATTR_COLD bool Vabsolute_difference___024root___trigger_anySet__stl(const VlUnpacked<QData/*63:0*/, 1> &in) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vabsolute_difference___024root___trigger_anySet__stl\n"); );
    // Locals
    IData/*31:0*/ n;
    // Body
    n = 0U;
    do {
        if (in[n]) {
            return (1U);
        }
        n = ((IData)(1U) + n);
    } while ((1U > n));
    return (0U);
}

VL_ATTR_COLD bool Vabsolute_difference___024root___eval_phase__stl(Vabsolute_difference___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vabsolute_difference___024root___eval_phase__stl\n"); );
    Vabsolute_difference__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Locals
    CData/*0:0*/ __VstlExecute;
    // Body
    {
        // Inlined CFunc: _eval_triggers_vec__stl
        vlSelfRef.__VstlTriggered[0U] = ((0xfffffffffffffffeULL 
                                          & vlSelfRef.__VstlTriggered[0U]) 
                                         | (IData)((IData)(vlSelfRef.__VstlFirstIteration)));
    }
#ifdef VL_DEBUG
    if (VL_UNLIKELY(vlSymsp->_vm_contextp__->debug())) {
        Vabsolute_difference___024root___dump_triggers__stl(vlSelfRef.__VstlTriggered, "stl"s);
    }
#endif
    __VstlExecute = Vabsolute_difference___024root___trigger_anySet__stl(vlSelfRef.__VstlTriggered);
    if (__VstlExecute) {
        {
            // Inlined CFunc: _eval_stl
            if ((1ULL & vlSelfRef.__VstlTriggered[0U])) {
                {
                    // Inlined CFunc: _ico_comb__TOP__0
                    vlSelfRef.DIFF = (0x000000ffU & 
                                      (((IData)(vlSelfRef.A) 
                                        >= (IData)(vlSelfRef.B))
                                        ? ((IData)(vlSelfRef.A) 
                                           - (IData)(vlSelfRef.B))
                                        : ((IData)(vlSelfRef.B) 
                                           - (IData)(vlSelfRef.A))));
                }
            }
        }
    }
    return (__VstlExecute);
}

bool Vabsolute_difference___024root___trigger_anySet__ico(const VlUnpacked<QData/*63:0*/, 2> &in);

#ifdef VL_DEBUG
VL_ATTR_COLD void Vabsolute_difference___024root___dump_triggers__ico(const VlUnpacked<QData/*63:0*/, 2> &triggers, const std::string &tag) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vabsolute_difference___024root___dump_triggers__ico\n"); );
    // Body
    if ((1U & (~ (IData)(Vabsolute_difference___024root___trigger_anySet__ico(triggers))))) {
        VL_DBG_MSGS("         No '" + tag + "' region triggers active\n");
    }
    if ((1U & (IData)(triggers[0U]))) {
        VL_DBG_MSGS("         '" + tag + "' region trigger index 0 is active: @( A)\n");
    }
    if ((1U & (IData)((triggers[0U] >> 1U)))) {
        VL_DBG_MSGS("         '" + tag + "' region trigger index 1 is active: @( B)\n");
    }
    if ((1U & (IData)(triggers[1U]))) {
        VL_DBG_MSGS("         '" + tag + "' region trigger index 64 is active: Internal 'ico' trigger - first iteration\n");
    }
}
#endif  // VL_DEBUG

VL_ATTR_COLD void Vabsolute_difference___024root___ctor_var_reset(Vabsolute_difference___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vabsolute_difference___024root___ctor_var_reset\n"); );
    Vabsolute_difference__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Body
    vlSelf->A = 0;
    vlSelf->B = 0;
    vlSelf->DIFF = 0;
    for (int __Vi0 = 0; __Vi0 < 1; ++__Vi0) {
        vlSelf->__VstlTriggered[__Vi0] = 0;
    }
    for (int __Vi0 = 0; __Vi0 < 2; ++__Vi0) {
        vlSelf->__VicoTriggered[__Vi0] = 0;
    }
    vlSelf->__Vtrigprevexpr___TOP__A__0 = 0;
    vlSelf->__Vtrigprevexpr___TOP__B__0 = 0;
    vlSelf->__VicoDidInit = 0;
}
