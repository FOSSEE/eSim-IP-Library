// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Symbol table internal header
//
// Internal details; most calling programs do not need this header,
// unless using verilator public meta comments.

#ifndef VERILATED_VHAMMING_DISTANCE__SYMS_H_
#define VERILATED_VHAMMING_DISTANCE__SYMS_H_  // guard

#include "verilated.h"

// INCLUDE MODEL CLASS

#include "Vhamming_distance.h"

// INCLUDE MODULE CLASSES
#include "Vhamming_distance___024root.h"

// SYMS CLASS (contains all model state)
class alignas(VL_CACHE_LINE_BYTES) Vhamming_distance__Syms final : public VerilatedSyms {
  public:
    // INTERNAL STATE
    Vhamming_distance* const __Vm_modelp;
    VlDeleter __Vm_deleter;
    bool __Vm_didInit = false;

    // MODULE INSTANCE STATE
    Vhamming_distance___024root    TOP;

    // CONSTRUCTORS
    Vhamming_distance__Syms(VerilatedContext* contextp, const char* namep, Vhamming_distance* modelp);
    ~Vhamming_distance__Syms();

    // METHODS
    const char* name() const { return TOP.vlNamep; }
};

#endif  // guard
