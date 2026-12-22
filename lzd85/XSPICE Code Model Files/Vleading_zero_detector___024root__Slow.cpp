// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design implementation internals
// See Vleading_zero_detector.h for the primary calling header

#include "Vleading_zero_detector__pch.h"

void Vleading_zero_detector___024root___ctor_var_reset(Vleading_zero_detector___024root* vlSelf);

Vleading_zero_detector___024root::Vleading_zero_detector___024root(Vleading_zero_detector__Syms* symsp, const char* namep)
 {
    vlSymsp = symsp;
    vlNamep = strdup(namep);
    // Reset structure values
    Vleading_zero_detector___024root___ctor_var_reset(this);
}

void Vleading_zero_detector___024root::__Vconfigure(bool first) {
    (void)first;  // Prevent unused variable warning
}

Vleading_zero_detector___024root::~Vleading_zero_detector___024root() {
    VL_DO_DANGLING(std::free(const_cast<char*>(vlNamep)), vlNamep);
}
