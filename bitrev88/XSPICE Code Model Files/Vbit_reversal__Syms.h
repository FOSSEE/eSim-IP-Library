// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Symbol table internal header
//
// Internal details; most calling programs do not need this header,
// unless using verilator public meta comments.

#ifndef VERILATED_VBIT_REVERSAL__SYMS_H_
#define VERILATED_VBIT_REVERSAL__SYMS_H_  // guard

#include "verilated.h"

// INCLUDE MODEL CLASS

#include "Vbit_reversal.h"

// INCLUDE MODULE CLASSES
#include "Vbit_reversal___024root.h"

// SYMS CLASS (contains all model state)
class alignas(VL_CACHE_LINE_BYTES) Vbit_reversal__Syms final : public VerilatedSyms {
  public:
    // INTERNAL STATE
    Vbit_reversal* const __Vm_modelp;
    VlDeleter __Vm_deleter;
    bool __Vm_didInit = false;

    // MODULE INSTANCE STATE
    Vbit_reversal___024root        TOP;

    // CONSTRUCTORS
    Vbit_reversal__Syms(VerilatedContext* contextp, const char* namep, Vbit_reversal* modelp);
    ~Vbit_reversal__Syms();

    // METHODS
    const char* name() const { return TOP.vlNamep; }
};

#endif  // guard
