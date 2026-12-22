// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design implementation internals
// See Vgray_to_binary.h for the primary calling header

#include "Vgray_to_binary__pch.h"

bool Vgray_to_binary___024root___trigger_anySet__ico(const VlUnpacked<QData/*63:0*/, 2> &in) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vgray_to_binary___024root___trigger_anySet__ico\n"); );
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
VL_ATTR_COLD void Vgray_to_binary___024root___dump_triggers__ico(const VlUnpacked<QData/*63:0*/, 2> &triggers, const std::string &tag);
#endif  // VL_DEBUG

bool Vgray_to_binary___024root___eval_phase__ico(Vgray_to_binary___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vgray_to_binary___024root___eval_phase__ico\n"); );
    Vgray_to_binary__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Locals
    CData/*0:0*/ __VicoExecute;
    // Body
    {
        // Inlined CFunc: _eval_triggers_vec__ico
        vlSelfRef.__VicoTriggered[0U] = (QData)((IData)(
                                                        ((IData)(vlSelfRef.G) 
                                                         != (IData)(vlSelfRef.__Vtrigprevexpr___TOP__G__0))));
        vlSelfRef.__Vtrigprevexpr___TOP__G__0 = vlSelfRef.G;
        if (VL_UNLIKELY(((1U & (~ (IData)(vlSelfRef.__VicoDidInit)))))) {
            vlSelfRef.__VicoDidInit = 1U;
            vlSelfRef.__VicoTriggered[0U] = (1ULL | vlSelfRef.__VicoTriggered[0U]);
        }
    }
#ifdef VL_DEBUG
    if (VL_UNLIKELY(vlSymsp->_vm_contextp__->debug())) {
        Vgray_to_binary___024root___dump_triggers__ico(vlSelfRef.__VicoTriggered, "ico"s);
    }
#endif
    __VicoExecute = Vgray_to_binary___024root___trigger_anySet__ico(vlSelfRef.__VicoTriggered);
    if (__VicoExecute) {
        {
            // Inlined CFunc: _eval_ico
            if ((1ULL & vlSelfRef.__VicoTriggered[0U])) {
                {
                    // Inlined CFunc: _ico_sequent__TOP__0
                    vlSelfRef.B = (((((2U & ((IData)(vlSelfRef.G) 
                                             >> 6U)) 
                                      | (1U & VL_REDXOR_32(
                                                           (3U 
                                                            & ((IData)(vlSelfRef.G) 
                                                               >> 6U))))) 
                                     << 6U) | (((2U 
                                                 & (VL_REDXOR_32(
                                                                 (7U 
                                                                  & ((IData)(vlSelfRef.G) 
                                                                     >> 5U))) 
                                                    << 1U)) 
                                                | (1U 
                                                   & VL_REDXOR_32(
                                                                  (0x0000000fU 
                                                                   & ((IData)(vlSelfRef.G) 
                                                                      >> 4U))))) 
                                               << 4U)) 
                                   | ((((2U & (VL_REDXOR_32(
                                                            (0x0000001fU 
                                                             & ((IData)(vlSelfRef.G) 
                                                                >> 3U))) 
                                               << 1U)) 
                                        | (1U & VL_REDXOR_32(
                                                             (0x0000003fU 
                                                              & ((IData)(vlSelfRef.G) 
                                                                 >> 2U))))) 
                                       << 2U) | ((2U 
                                                  & (VL_REDXOR_32(
                                                                  (0x0000007fU 
                                                                   & ((IData)(vlSelfRef.G) 
                                                                      >> 1U))) 
                                                     << 1U)) 
                                                 | (1U 
                                                    & VL_REDXOR_8(vlSelfRef.G)))));
                }
            }
        }
    }
    return (__VicoExecute);
}

void Vgray_to_binary___024root___eval(Vgray_to_binary___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vgray_to_binary___024root___eval\n"); );
    Vgray_to_binary__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Locals
    IData/*31:0*/ __VicoIterCount;
    // Body
    __VicoIterCount = 0U;
    do {
        if (VL_UNLIKELY(((0x00002710U < __VicoIterCount)))) {
#ifdef VL_DEBUG
            Vgray_to_binary___024root___dump_triggers__ico(vlSelfRef.__VicoTriggered, "ico"s);
#endif
            VL_FATAL_MT("gray_to_binary.v", 3, "", "DIDNOTCONVERGE: Input combinational region did not converge after '--converge-limit' of 10000 tries");
        }
        __VicoIterCount = ((IData)(1U) + __VicoIterCount);
        vlSelfRef.__VicoPhaseResult = Vgray_to_binary___024root___eval_phase__ico(vlSelf);
    } while (vlSelfRef.__VicoPhaseResult);
}

#ifdef VL_DEBUG
void Vgray_to_binary___024root___eval_debug_assertions(Vgray_to_binary___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vgray_to_binary___024root___eval_debug_assertions\n"); );
    Vgray_to_binary__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
}
#endif  // VL_DEBUG
