// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design implementation internals
// See Vgray_to_binary.h for the primary calling header

#include "Vgray_to_binary__pch.h"

void Vgray_to_binary___024root___ctor_var_reset(Vgray_to_binary___024root* vlSelf);

Vgray_to_binary___024root::Vgray_to_binary___024root(Vgray_to_binary__Syms* symsp, const char* namep)
 {
    vlSymsp = symsp;
    vlNamep = strdup(namep);
    // Reset structure values
    Vgray_to_binary___024root___ctor_var_reset(this);
}

void Vgray_to_binary___024root::__Vconfigure(bool first) {
    (void)first;  // Prevent unused variable warning
}

Vgray_to_binary___024root::~Vgray_to_binary___024root() {
    VL_DO_DANGLING(std::free(const_cast<char*>(vlNamep)), vlNamep);
}
