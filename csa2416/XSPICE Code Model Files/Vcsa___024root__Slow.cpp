// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design implementation internals
// See Vcsa.h for the primary calling header

#include "Vcsa__pch.h"

void Vcsa___024root___ctor_var_reset(Vcsa___024root* vlSelf);

Vcsa___024root::Vcsa___024root(Vcsa__Syms* symsp, const char* namep)
 {
    vlSymsp = symsp;
    vlNamep = strdup(namep);
    // Reset structure values
    Vcsa___024root___ctor_var_reset(this);
}

void Vcsa___024root::__Vconfigure(bool first) {
    (void)first;  // Prevent unused variable warning
}

Vcsa___024root::~Vcsa___024root() {
    VL_DO_DANGLING(std::free(const_cast<char*>(vlNamep)), vlNamep);
}
