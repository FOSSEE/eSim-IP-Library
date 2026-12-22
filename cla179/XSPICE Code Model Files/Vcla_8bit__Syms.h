// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Symbol table internal header
//
// Internal details; most calling programs do not need this header,
// unless using verilator public meta comments.

#ifndef VERILATED_VCLA_8BIT__SYMS_H_
#define VERILATED_VCLA_8BIT__SYMS_H_  // guard

#include "verilated.h"

// INCLUDE MODEL CLASS

#include "Vcla_8bit.h"

// INCLUDE MODULE CLASSES
#include "Vcla_8bit___024root.h"

// SYMS CLASS (contains all model state)
class alignas(VL_CACHE_LINE_BYTES) Vcla_8bit__Syms final : public VerilatedSyms {
  public:
    // INTERNAL STATE
    Vcla_8bit* const __Vm_modelp;
    VlDeleter __Vm_deleter;
    bool __Vm_didInit = false;

    // MODULE INSTANCE STATE
    Vcla_8bit___024root            TOP;

    // CONSTRUCTORS
    Vcla_8bit__Syms(VerilatedContext* contextp, const char* namep, Vcla_8bit* modelp);
    ~Vcla_8bit__Syms();

    // METHODS
    const char* name() const { return TOP.vlNamep; }
};

#endif  // guard
