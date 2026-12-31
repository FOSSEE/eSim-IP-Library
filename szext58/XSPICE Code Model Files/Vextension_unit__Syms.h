// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Symbol table internal header
//
// Internal details; most calling programs do not need this header,
// unless using verilator public meta comments.

#ifndef VERILATED_VEXTENSION_UNIT__SYMS_H_
#define VERILATED_VEXTENSION_UNIT__SYMS_H_  // guard

#include "verilated.h"

// INCLUDE MODEL CLASS

#include "Vextension_unit.h"

// INCLUDE MODULE CLASSES
#include "Vextension_unit___024root.h"

// SYMS CLASS (contains all model state)
class alignas(VL_CACHE_LINE_BYTES) Vextension_unit__Syms final : public VerilatedSyms {
  public:
    // INTERNAL STATE
    Vextension_unit* const __Vm_modelp;
    VlDeleter __Vm_deleter;
    bool __Vm_didInit = false;

    // MODULE INSTANCE STATE
    Vextension_unit___024root      TOP;

    // CONSTRUCTORS
    Vextension_unit__Syms(VerilatedContext* contextp, const char* namep, Vextension_unit* modelp);
    ~Vextension_unit__Syms();

    // METHODS
    const char* name() const { return TOP.vlNamep; }
};

#endif  // guard
