// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design implementation internals
// See Vcla_8bit.h for the primary calling header

#include "Vcla_8bit__pch.h"

VL_ATTR_COLD void Vcla_8bit___024root___eval_static(Vcla_8bit___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vcla_8bit___024root___eval_static\n"); );
    Vcla_8bit__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Body
    vlSelfRef.__Vtrigprevexpr___TOP__A__0 = vlSelfRef.A;
    vlSelfRef.__Vtrigprevexpr___TOP__B__0 = vlSelfRef.B;
    vlSelfRef.__Vtrigprevexpr___TOP__Cin__0 = vlSelfRef.Cin;
}

VL_ATTR_COLD void Vcla_8bit___024root___eval_initial(Vcla_8bit___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vcla_8bit___024root___eval_initial\n"); );
    Vcla_8bit__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
}

VL_ATTR_COLD void Vcla_8bit___024root___eval_final(Vcla_8bit___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vcla_8bit___024root___eval_final\n"); );
    Vcla_8bit__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
}

#ifdef VL_DEBUG
VL_ATTR_COLD void Vcla_8bit___024root___dump_triggers__stl(const VlUnpacked<QData/*63:0*/, 1> &triggers, const std::string &tag);
#endif  // VL_DEBUG
VL_ATTR_COLD bool Vcla_8bit___024root___eval_phase__stl(Vcla_8bit___024root* vlSelf);

VL_ATTR_COLD void Vcla_8bit___024root___eval_settle(Vcla_8bit___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vcla_8bit___024root___eval_settle\n"); );
    Vcla_8bit__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Locals
    IData/*31:0*/ __VstlIterCount;
    // Body
    __VstlIterCount = 0U;
    vlSelfRef.__VstlFirstIteration = 1U;
    do {
        if (VL_UNLIKELY(((0x00002710U < __VstlIterCount)))) {
#ifdef VL_DEBUG
            Vcla_8bit___024root___dump_triggers__stl(vlSelfRef.__VstlTriggered, "stl"s);
#endif
            VL_FATAL_MT("cla_8bit.v", 3, "", "DIDNOTCONVERGE: Settle region did not converge after '--converge-limit' of 10000 tries");
        }
        __VstlIterCount = ((IData)(1U) + __VstlIterCount);
        vlSelfRef.__VstlPhaseResult = Vcla_8bit___024root___eval_phase__stl(vlSelf);
        vlSelfRef.__VstlFirstIteration = 0U;
    } while (vlSelfRef.__VstlPhaseResult);
}

VL_ATTR_COLD bool Vcla_8bit___024root___trigger_anySet__stl(const VlUnpacked<QData/*63:0*/, 1> &in);

#ifdef VL_DEBUG
VL_ATTR_COLD void Vcla_8bit___024root___dump_triggers__stl(const VlUnpacked<QData/*63:0*/, 1> &triggers, const std::string &tag) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vcla_8bit___024root___dump_triggers__stl\n"); );
    // Body
    if ((1U & (~ (IData)(Vcla_8bit___024root___trigger_anySet__stl(triggers))))) {
        VL_DBG_MSGS("         No '" + tag + "' region triggers active\n");
    }
    if ((1U & (IData)(triggers[0U]))) {
        VL_DBG_MSGS("         '" + tag + "' region trigger index 0 is active: Internal 'stl' trigger - first iteration\n");
    }
}
#endif  // VL_DEBUG

VL_ATTR_COLD bool Vcla_8bit___024root___trigger_anySet__stl(const VlUnpacked<QData/*63:0*/, 1> &in) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vcla_8bit___024root___trigger_anySet__stl\n"); );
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

VL_ATTR_COLD void Vcla_8bit___024root___stl_sequent__TOP__0(Vcla_8bit___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vcla_8bit___024root___stl_sequent__TOP__0\n"); );
    Vcla_8bit__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Locals
    CData/*0:0*/ cla_8bit__DOT__C4;
    cla_8bit__DOT__C4 = 0;
    CData/*0:0*/ __VdfgRegularize_h6e95ff9d_0_0;
    __VdfgRegularize_h6e95ff9d_0_0 = 0;
    CData/*0:0*/ __VdfgRegularize_h6e95ff9d_0_1;
    __VdfgRegularize_h6e95ff9d_0_1 = 0;
    CData/*0:0*/ __VdfgRegularize_h6e95ff9d_0_2;
    __VdfgRegularize_h6e95ff9d_0_2 = 0;
    CData/*0:0*/ __VdfgRegularize_h6e95ff9d_0_3;
    __VdfgRegularize_h6e95ff9d_0_3 = 0;
    // Body
    vlSelfRef.cla_8bit__DOT__P = ((IData)(vlSelfRef.A) 
                                  ^ (IData)(vlSelfRef.B));
    vlSelfRef.cla_8bit__DOT__G = ((IData)(vlSelfRef.A) 
                                  & (IData)(vlSelfRef.B));
    __VdfgRegularize_h6e95ff9d_0_0 = (1U & ((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                            | ((IData)(vlSelfRef.Cin) 
                                               & (IData)(vlSelfRef.cla_8bit__DOT__P))));
    cla_8bit__DOT__C4 = (1U & (((IData)(vlSelfRef.Cin) 
                                & (0x0000000fU == (0x0000000fU 
                                                   & (IData)(vlSelfRef.cla_8bit__DOT__P)))) 
                               | (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                   >> 3U) | ((((IData)(vlSelfRef.cla_8bit__DOT__P) 
                                               >> 3U) 
                                              & ((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                                 >> 2U)) 
                                             | (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                                 & (0x0eU 
                                                    == 
                                                    (0x0eU 
                                                     & (IData)(vlSelfRef.cla_8bit__DOT__P)))) 
                                                | (IData)(
                                                          (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                                            >> 1U) 
                                                           & (0x0cU 
                                                              == 
                                                              (0x0cU 
                                                               & (IData)(vlSelfRef.cla_8bit__DOT__P))))))))));
    __VdfgRegularize_h6e95ff9d_0_1 = (1U & (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                             >> 1U) 
                                            | (((IData)(vlSelfRef.cla_8bit__DOT__P) 
                                                >> 1U) 
                                               & (IData)(__VdfgRegularize_h6e95ff9d_0_0))));
    vlSelfRef.Cout = (1U & ((IData)(((0xf0U == (0xf0U 
                                                & (IData)(vlSelfRef.cla_8bit__DOT__P))) 
                                     & (IData)(cla_8bit__DOT__C4))) 
                            | (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                >> 7U) | ((((IData)(vlSelfRef.cla_8bit__DOT__P) 
                                            >> 7U) 
                                           & ((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                              >> 6U)) 
                                          | ((IData)(
                                                     (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                                       >> 4U) 
                                                      & (0xe0U 
                                                         == 
                                                         (0xe0U 
                                                          & (IData)(vlSelfRef.cla_8bit__DOT__P))))) 
                                             | (IData)(
                                                       (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                                         >> 5U) 
                                                        & (0xc0U 
                                                           == 
                                                           (0xc0U 
                                                            & (IData)(vlSelfRef.cla_8bit__DOT__P))))))))));
    __VdfgRegularize_h6e95ff9d_0_2 = (1U & (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                             >> 4U) 
                                            | (((IData)(vlSelfRef.cla_8bit__DOT__P) 
                                                >> 4U) 
                                               & (IData)(cla_8bit__DOT__C4))));
    __VdfgRegularize_h6e95ff9d_0_3 = (1U & (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                             >> 5U) 
                                            | (((IData)(vlSelfRef.cla_8bit__DOT__P) 
                                                >> 5U) 
                                               & (IData)(__VdfgRegularize_h6e95ff9d_0_2))));
    vlSelfRef.SUM = ((((((2U & (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                 >> 5U) | (((IData)(vlSelfRef.cla_8bit__DOT__P) 
                                            >> 5U) 
                                           & ((IData)(__VdfgRegularize_h6e95ff9d_0_3) 
                                              << 1U)))) 
                         | (IData)(__VdfgRegularize_h6e95ff9d_0_3)) 
                        << 6U) | (((IData)(__VdfgRegularize_h6e95ff9d_0_2) 
                                   << 5U) | ((IData)(cla_8bit__DOT__C4) 
                                             << 4U))) 
                      | ((((2U & (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                   >> 1U) | (((IData)(vlSelfRef.cla_8bit__DOT__P) 
                                              >> 1U) 
                                             & ((IData)(__VdfgRegularize_h6e95ff9d_0_1) 
                                                << 1U)))) 
                           | (IData)(__VdfgRegularize_h6e95ff9d_0_1)) 
                          << 2U) | (((IData)(__VdfgRegularize_h6e95ff9d_0_0) 
                                     << 1U) | (IData)(vlSelfRef.Cin)))) 
                     ^ (IData)(vlSelfRef.cla_8bit__DOT__P));
}

VL_ATTR_COLD bool Vcla_8bit___024root___eval_phase__stl(Vcla_8bit___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vcla_8bit___024root___eval_phase__stl\n"); );
    Vcla_8bit__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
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
        Vcla_8bit___024root___dump_triggers__stl(vlSelfRef.__VstlTriggered, "stl"s);
    }
#endif
    __VstlExecute = Vcla_8bit___024root___trigger_anySet__stl(vlSelfRef.__VstlTriggered);
    if (__VstlExecute) {
        {
            // Inlined CFunc: _eval_stl
            if ((1ULL & vlSelfRef.__VstlTriggered[0U])) {
                Vcla_8bit___024root___stl_sequent__TOP__0(vlSelf);
            }
        }
    }
    return (__VstlExecute);
}

bool Vcla_8bit___024root___trigger_anySet__ico(const VlUnpacked<QData/*63:0*/, 2> &in);

#ifdef VL_DEBUG
VL_ATTR_COLD void Vcla_8bit___024root___dump_triggers__ico(const VlUnpacked<QData/*63:0*/, 2> &triggers, const std::string &tag) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vcla_8bit___024root___dump_triggers__ico\n"); );
    // Body
    if ((1U & (~ (IData)(Vcla_8bit___024root___trigger_anySet__ico(triggers))))) {
        VL_DBG_MSGS("         No '" + tag + "' region triggers active\n");
    }
    if ((1U & (IData)(triggers[0U]))) {
        VL_DBG_MSGS("         '" + tag + "' region trigger index 0 is active: @( A)\n");
    }
    if ((1U & (IData)((triggers[0U] >> 1U)))) {
        VL_DBG_MSGS("         '" + tag + "' region trigger index 1 is active: @( B)\n");
    }
    if ((1U & (IData)((triggers[0U] >> 2U)))) {
        VL_DBG_MSGS("         '" + tag + "' region trigger index 2 is active: @( Cin)\n");
    }
    if ((1U & (IData)(triggers[1U]))) {
        VL_DBG_MSGS("         '" + tag + "' region trigger index 64 is active: Internal 'ico' trigger - first iteration\n");
    }
}
#endif  // VL_DEBUG

VL_ATTR_COLD void Vcla_8bit___024root___ctor_var_reset(Vcla_8bit___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vcla_8bit___024root___ctor_var_reset\n"); );
    Vcla_8bit__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Body
    vlSelf->A = 0;
    vlSelf->B = 0;
    vlSelf->Cin = 0;
    vlSelf->SUM = 0;
    vlSelf->Cout = 0;
    vlSelf->cla_8bit__DOT__P = 0;
    vlSelf->cla_8bit__DOT__G = 0;
    for (int __Vi0 = 0; __Vi0 < 1; ++__Vi0) {
        vlSelf->__VstlTriggered[__Vi0] = 0;
    }
    for (int __Vi0 = 0; __Vi0 < 2; ++__Vi0) {
        vlSelf->__VicoTriggered[__Vi0] = 0;
    }
    vlSelf->__Vtrigprevexpr___TOP__A__0 = 0;
    vlSelf->__Vtrigprevexpr___TOP__B__0 = 0;
    vlSelf->__Vtrigprevexpr___TOP__Cin__0 = 0;
    vlSelf->__VicoDidInit = 0;
}
