// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Symbol table internal header
//
// Internal details; most calling programs do not need this header,
// unless using verilator public meta comments.

#ifndef VERILATED_VABSOLUTE_DIFFERENCE__SYMS_H_
#define VERILATED_VABSOLUTE_DIFFERENCE__SYMS_H_  // guard

#include "verilated.h"

// INCLUDE MODEL CLASS

#include "Vabsolute_difference.h"

// INCLUDE MODULE CLASSES
#include "Vabsolute_difference___024root.h"

// SYMS CLASS (contains all model state)
class alignas(VL_CACHE_LINE_BYTES) Vabsolute_difference__Syms final : public VerilatedSyms {
  public:
    // INTERNAL STATE
    Vabsolute_difference* const __Vm_modelp;
    VlDeleter __Vm_deleter;
    bool __Vm_didInit = false;

    // MODULE INSTANCE STATE
    Vabsolute_difference___024root TOP;

    // CONSTRUCTORS
    Vabsolute_difference__Syms(VerilatedContext* contextp, const char* namep, Vabsolute_difference* modelp);
    ~Vabsolute_difference__Syms();

    // METHODS
    const char* name() const { return TOP.vlNamep; }
};

#endif  // guard
