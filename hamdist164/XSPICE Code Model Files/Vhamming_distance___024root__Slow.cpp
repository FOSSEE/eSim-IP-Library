// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design implementation internals
// See Vhamming_distance.h for the primary calling header

#include "Vhamming_distance__pch.h"

void Vhamming_distance___024root___ctor_var_reset(Vhamming_distance___024root* vlSelf);

Vhamming_distance___024root::Vhamming_distance___024root(Vhamming_distance__Syms* symsp, const char* namep)
 {
    vlSymsp = symsp;
    vlNamep = strdup(namep);
    // Reset structure values
    Vhamming_distance___024root___ctor_var_reset(this);
}

void Vhamming_distance___024root::__Vconfigure(bool first) {
    (void)first;  // Prevent unused variable warning
}

Vhamming_distance___024root::~Vhamming_distance___024root() {
    VL_DO_DANGLING(std::free(const_cast<char*>(vlNamep)), vlNamep);
}
