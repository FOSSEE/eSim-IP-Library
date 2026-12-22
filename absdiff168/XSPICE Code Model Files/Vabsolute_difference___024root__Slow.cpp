// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design implementation internals
// See Vabsolute_difference.h for the primary calling header

#include "Vabsolute_difference__pch.h"

void Vabsolute_difference___024root___ctor_var_reset(Vabsolute_difference___024root* vlSelf);

Vabsolute_difference___024root::Vabsolute_difference___024root(Vabsolute_difference__Syms* symsp, const char* namep)
 {
    vlSymsp = symsp;
    vlNamep = strdup(namep);
    // Reset structure values
    Vabsolute_difference___024root___ctor_var_reset(this);
}

void Vabsolute_difference___024root::__Vconfigure(bool first) {
    (void)first;  // Prevent unused variable warning
}

Vabsolute_difference___024root::~Vabsolute_difference___024root() {
    VL_DO_DANGLING(std::free(const_cast<char*>(vlNamep)), vlNamep);
}
