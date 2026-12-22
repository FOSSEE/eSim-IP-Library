// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design implementation internals
// See Vcla_8bit.h for the primary calling header

#include "Vcla_8bit__pch.h"

void Vcla_8bit___024root___ctor_var_reset(Vcla_8bit___024root* vlSelf);

Vcla_8bit___024root::Vcla_8bit___024root(Vcla_8bit__Syms* symsp, const char* namep)
 {
    vlSymsp = symsp;
    vlNamep = strdup(namep);
    // Reset structure values
    Vcla_8bit___024root___ctor_var_reset(this);
}

void Vcla_8bit___024root::__Vconfigure(bool first) {
    (void)first;  // Prevent unused variable warning
}

Vcla_8bit___024root::~Vcla_8bit___024root() {
    VL_DO_DANGLING(std::free(const_cast<char*>(vlNamep)), vlNamep);
}
