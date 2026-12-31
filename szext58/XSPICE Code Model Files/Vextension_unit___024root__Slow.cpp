// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design implementation internals
// See Vextension_unit.h for the primary calling header

#include "Vextension_unit__pch.h"

void Vextension_unit___024root___ctor_var_reset(Vextension_unit___024root* vlSelf);

Vextension_unit___024root::Vextension_unit___024root(Vextension_unit__Syms* symsp, const char* namep)
 {
    vlSymsp = symsp;
    vlNamep = strdup(namep);
    // Reset structure values
    Vextension_unit___024root___ctor_var_reset(this);
}

void Vextension_unit___024root::__Vconfigure(bool first) {
    (void)first;  // Prevent unused variable warning
}

Vextension_unit___024root::~Vextension_unit___024root() {
    VL_DO_DANGLING(std::free(const_cast<char*>(vlNamep)), vlNamep);
}
