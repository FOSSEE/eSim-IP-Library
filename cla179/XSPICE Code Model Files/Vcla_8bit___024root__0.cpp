// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design implementation internals
// See Vcla_8bit.h for the primary calling header

#include "Vcla_8bit__pch.h"

bool Vcla_8bit___024root___trigger_anySet__ico(const VlUnpacked<QData/*63:0*/, 2> &in) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vcla_8bit___024root___trigger_anySet__ico\n"); );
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

void Vcla_8bit___024root___eval_ico(Vcla_8bit___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vcla_8bit___024root___eval_ico\n"); );
    Vcla_8bit__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Body
    if ((3ULL & vlSelfRef.__VicoTriggered[0U])) {
        {
            // Inlined CFunc: _ico_comb__TOP__0
            vlSelfRef.cla_8bit__DOT__P = ((IData)(vlSelfRef.A) 
                                          ^ (IData)(vlSelfRef.B));
            vlSelfRef.cla_8bit__DOT__G = ((IData)(vlSelfRef.A) 
                                          & (IData)(vlSelfRef.B));
        }
    }
    if ((7ULL & vlSelfRef.__VicoTriggered[0U])) {
        {
            // Inlined CFunc: _ico_comb__TOP__1
            CData/*0:0*/ __Vinline_0__ico_comb__TOP__1_cla_8bit__DOT__C4;
            __Vinline_0__ico_comb__TOP__1_cla_8bit__DOT__C4 = 0;
            CData/*0:0*/ __Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_0;
            __Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_0 = 0;
            CData/*0:0*/ __Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_1;
            __Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_1 = 0;
            CData/*0:0*/ __Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_2;
            __Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_2 = 0;
            CData/*0:0*/ __Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_3;
            __Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_3 = 0;
            __Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_0 
                = (1U & ((IData)(vlSelfRef.cla_8bit__DOT__G) 
                         | ((IData)(vlSelfRef.Cin) 
                            & (IData)(vlSelfRef.cla_8bit__DOT__P))));
            __Vinline_0__ico_comb__TOP__1_cla_8bit__DOT__C4 
                = (1U & (((IData)(vlSelfRef.Cin) & 
                          (0x0000000fU == (0x0000000fU 
                                           & (IData)(vlSelfRef.cla_8bit__DOT__P)))) 
                         | (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                             >> 3U) | ((((IData)(vlSelfRef.cla_8bit__DOT__P) 
                                         >> 3U) & ((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                                   >> 2U)) 
                                       | (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                           & (0x0eU 
                                              == (0x0eU 
                                                  & (IData)(vlSelfRef.cla_8bit__DOT__P)))) 
                                          | (IData)(
                                                    (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                                      >> 1U) 
                                                     & (0x0cU 
                                                        == 
                                                        (0x0cU 
                                                         & (IData)(vlSelfRef.cla_8bit__DOT__P))))))))));
            __Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_1 
                = (1U & (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                          >> 1U) | (((IData)(vlSelfRef.cla_8bit__DOT__P) 
                                     >> 1U) & __Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_0)));
            vlSelfRef.Cout = (1U & ((IData)(((0xf0U 
                                              == (0xf0U 
                                                  & (IData)(vlSelfRef.cla_8bit__DOT__P))) 
                                             & __Vinline_0__ico_comb__TOP__1_cla_8bit__DOT__C4)) 
                                    | (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                        >> 7U) | ((
                                                   ((IData)(vlSelfRef.cla_8bit__DOT__P) 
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
            __Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_2 
                = (1U & (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                          >> 4U) | (((IData)(vlSelfRef.cla_8bit__DOT__P) 
                                     >> 4U) & __Vinline_0__ico_comb__TOP__1_cla_8bit__DOT__C4)));
            __Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_3 
                = (1U & (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                          >> 5U) | (((IData)(vlSelfRef.cla_8bit__DOT__P) 
                                     >> 5U) & __Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_2)));
            vlSelfRef.SUM = ((((((2U & (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                         >> 5U) | (
                                                   ((IData)(vlSelfRef.cla_8bit__DOT__P) 
                                                    >> 5U) 
                                                   & ((IData)(__Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_3) 
                                                      << 1U)))) 
                                 | __Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_3) 
                                << 6U) | (((IData)(__Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_2) 
                                           << 5U) | 
                                          ((IData)(__Vinline_0__ico_comb__TOP__1_cla_8bit__DOT__C4) 
                                           << 4U))) 
                              | ((((2U & (((IData)(vlSelfRef.cla_8bit__DOT__G) 
                                           >> 1U) | 
                                          (((IData)(vlSelfRef.cla_8bit__DOT__P) 
                                            >> 1U) 
                                           & ((IData)(__Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_1) 
                                              << 1U)))) 
                                   | __Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_1) 
                                  << 2U) | (((IData)(__Vinline_0__ico_comb__TOP__1___VdfgRegularize_h6e95ff9d_0_0) 
                                             << 1U) 
                                            | (IData)(vlSelfRef.Cin)))) 
                             ^ (IData)(vlSelfRef.cla_8bit__DOT__P));
        }
    }
}

#ifdef VL_DEBUG
VL_ATTR_COLD void Vcla_8bit___024root___dump_triggers__ico(const VlUnpacked<QData/*63:0*/, 2> &triggers, const std::string &tag);
#endif  // VL_DEBUG

bool Vcla_8bit___024root___eval_phase__ico(Vcla_8bit___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vcla_8bit___024root___eval_phase__ico\n"); );
    Vcla_8bit__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Locals
    CData/*0:0*/ __VicoExecute;
    // Body
    {
        // Inlined CFunc: _eval_triggers_vec__ico
        vlSelfRef.__VicoTriggered[0U] = (QData)((IData)(
                                                        ((((IData)(vlSelfRef.Cin) 
                                                           != (IData)(vlSelfRef.__Vtrigprevexpr___TOP__Cin__0)) 
                                                          << 2U) 
                                                         | ((((IData)(vlSelfRef.B) 
                                                              != (IData)(vlSelfRef.__Vtrigprevexpr___TOP__B__0)) 
                                                             << 1U) 
                                                            | ((IData)(vlSelfRef.A) 
                                                               != (IData)(vlSelfRef.__Vtrigprevexpr___TOP__A__0))))));
        vlSelfRef.__Vtrigprevexpr___TOP__A__0 = vlSelfRef.A;
        vlSelfRef.__Vtrigprevexpr___TOP__B__0 = vlSelfRef.B;
        vlSelfRef.__Vtrigprevexpr___TOP__Cin__0 = vlSelfRef.Cin;
        if (VL_UNLIKELY(((1U & (~ (IData)(vlSelfRef.__VicoDidInit)))))) {
            vlSelfRef.__VicoDidInit = 1U;
            vlSelfRef.__VicoTriggered[0U] = (1ULL | vlSelfRef.__VicoTriggered[0U]);
            vlSelfRef.__VicoTriggered[0U] = (2ULL | vlSelfRef.__VicoTriggered[0U]);
            vlSelfRef.__VicoTriggered[0U] = (4ULL | vlSelfRef.__VicoTriggered[0U]);
        }
    }
#ifdef VL_DEBUG
    if (VL_UNLIKELY(vlSymsp->_vm_contextp__->debug())) {
        Vcla_8bit___024root___dump_triggers__ico(vlSelfRef.__VicoTriggered, "ico"s);
    }
#endif
    __VicoExecute = Vcla_8bit___024root___trigger_anySet__ico(vlSelfRef.__VicoTriggered);
    if (__VicoExecute) {
        Vcla_8bit___024root___eval_ico(vlSelf);
    }
    return (__VicoExecute);
}

void Vcla_8bit___024root___eval(Vcla_8bit___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vcla_8bit___024root___eval\n"); );
    Vcla_8bit__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Locals
    IData/*31:0*/ __VicoIterCount;
    // Body
    __VicoIterCount = 0U;
    do {
        if (VL_UNLIKELY(((0x00002710U < __VicoIterCount)))) {
#ifdef VL_DEBUG
            Vcla_8bit___024root___dump_triggers__ico(vlSelfRef.__VicoTriggered, "ico"s);
#endif
            VL_FATAL_MT("cla_8bit.v", 3, "", "DIDNOTCONVERGE: Input combinational region did not converge after '--converge-limit' of 10000 tries");
        }
        __VicoIterCount = ((IData)(1U) + __VicoIterCount);
        vlSelfRef.__VicoPhaseResult = Vcla_8bit___024root___eval_phase__ico(vlSelf);
    } while (vlSelfRef.__VicoPhaseResult);
}

#ifdef VL_DEBUG
void Vcla_8bit___024root___eval_debug_assertions(Vcla_8bit___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vcla_8bit___024root___eval_debug_assertions\n"); );
    Vcla_8bit__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Body
    if (VL_UNLIKELY(((vlSelfRef.Cin & 0xfeU)))) {
        Verilated::overWidthError("Cin");
    }
}
#endif  // VL_DEBUG
