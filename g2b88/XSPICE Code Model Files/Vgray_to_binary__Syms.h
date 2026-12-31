// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Symbol table internal header
//
// Internal details; most calling programs do not need this header,
// unless using verilator public meta comments.

#ifndef VERILATED_VGRAY_TO_BINARY__SYMS_H_
#define VERILATED_VGRAY_TO_BINARY__SYMS_H_  // guard

#include "verilated.h"

// INCLUDE MODEL CLASS

#include "Vgray_to_binary.h"

// INCLUDE MODULE CLASSES
#include "Vgray_to_binary___024root.h"

// SYMS CLASS (contains all model state)
class alignas(VL_CACHE_LINE_BYTES) Vgray_to_binary__Syms final : public VerilatedSyms {
  public:
    // INTERNAL STATE
    Vgray_to_binary* const __Vm_modelp;
    VlDeleter __Vm_deleter;
    bool __Vm_didInit = false;

    // MODULE INSTANCE STATE
    Vgray_to_binary___024root      TOP;

    // CONSTRUCTORS
    Vgray_to_binary__Syms(VerilatedContext* contextp, const char* namep, Vgray_to_binary* modelp);
    ~Vgray_to_binary__Syms();

    // METHODS
    const char* name() const { return TOP.vlNamep; }
};

#endif  // guard
