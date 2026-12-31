// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Symbol table internal header
//
// Internal details; most calling programs do not need this header,
// unless using verilator public meta comments.

#ifndef VERILATED_VLEADING_ZERO_DETECTOR__SYMS_H_
#define VERILATED_VLEADING_ZERO_DETECTOR__SYMS_H_  // guard

#include "verilated.h"

// INCLUDE MODEL CLASS

#include "Vleading_zero_detector.h"

// INCLUDE MODULE CLASSES
#include "Vleading_zero_detector___024root.h"

// SYMS CLASS (contains all model state)
class alignas(VL_CACHE_LINE_BYTES) Vleading_zero_detector__Syms final : public VerilatedSyms {
  public:
    // INTERNAL STATE
    Vleading_zero_detector* const __Vm_modelp;
    VlDeleter __Vm_deleter;
    bool __Vm_didInit = false;

    // MODULE INSTANCE STATE
    Vleading_zero_detector___024root TOP;

    // CONSTRUCTORS
    Vleading_zero_detector__Syms(VerilatedContext* contextp, const char* namep, Vleading_zero_detector* modelp);
    ~Vleading_zero_detector__Syms();

    // METHODS
    const char* name() const { return TOP.vlNamep; }
};

#endif  // guard
