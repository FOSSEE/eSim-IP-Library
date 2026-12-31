// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Model implementation (design independent parts)

#include "Vextension_unit__pch.h"

//============================================================
// Constructors

Vextension_unit::Vextension_unit(VerilatedContext* _vcontextp__, const char* _vcname__)
    : VerilatedModel{*_vcontextp__}
    , vlSymsp{new Vextension_unit__Syms(contextp(), _vcname__, this)}
    , data_in{vlSymsp->TOP.data_in}
    , mode{vlSymsp->TOP.mode}
    , data_out{vlSymsp->TOP.data_out}
    , rootp{&(vlSymsp->TOP)}
{
    // Register model with the context
    contextp()->addModel(this);
}

Vextension_unit::Vextension_unit(const char* _vcname__)
    : Vextension_unit(Verilated::threadContextp(), _vcname__)
{
}

//============================================================
// Destructor

Vextension_unit::~Vextension_unit() {
    delete vlSymsp;
}

//============================================================
// Evaluation function

#ifdef VL_DEBUG
void Vextension_unit___024root___eval_debug_assertions(Vextension_unit___024root* vlSelf);
#endif  // VL_DEBUG
void Vextension_unit___024root___eval_static(Vextension_unit___024root* vlSelf);
void Vextension_unit___024root___eval_initial(Vextension_unit___024root* vlSelf);
void Vextension_unit___024root___eval_settle(Vextension_unit___024root* vlSelf);
void Vextension_unit___024root___eval(Vextension_unit___024root* vlSelf);

void Vextension_unit::eval_step() {
    VL_DEBUG_IF(VL_DBG_MSGF("+++++TOP Evaluate Vextension_unit::eval_step\n"); );
#ifdef VL_DEBUG
    // Debug assertions
    Vextension_unit___024root___eval_debug_assertions(&(vlSymsp->TOP));
#endif  // VL_DEBUG
    vlSymsp->__Vm_deleter.deleteAll();
    if (VL_UNLIKELY(!vlSymsp->__Vm_didInit)) {
        VL_DEBUG_IF(VL_DBG_MSGF("+ Initial\n"););
        Vextension_unit___024root___eval_static(&(vlSymsp->TOP));
        Vextension_unit___024root___eval_initial(&(vlSymsp->TOP));
        Vextension_unit___024root___eval_settle(&(vlSymsp->TOP));
        vlSymsp->__Vm_didInit = true;
    }
    VL_DEBUG_IF(VL_DBG_MSGF("+ Eval\n"););
    Vextension_unit___024root___eval(&(vlSymsp->TOP));
    // Evaluate cleanup
    Verilated::endOfEval(vlSymsp->__Vm_evalMsgQp);
}

//============================================================
// Events and timing
bool Vextension_unit::eventsPending() { return false; }

uint64_t Vextension_unit::nextTimeSlot() {
    VL_FATAL_MT(__FILE__, __LINE__, "", "No delays in the design");
    return 0;
}

//============================================================
// Utilities

const char* Vextension_unit::name() const {
    return vlSymsp->name();
}

//============================================================
// Invoke final blocks

void Vextension_unit___024root___eval_final(Vextension_unit___024root* vlSelf);

VL_ATTR_COLD void Vextension_unit::final() {
    contextp()->executingFinal(true);
    Vextension_unit___024root___eval_final(&(vlSymsp->TOP));
    contextp()->executingFinal(false);
}

//============================================================
// Implementations of abstract methods from VerilatedModel

const char* Vextension_unit::hierName() const { return vlSymsp->name(); }
const char* Vextension_unit::modelName() const { return "Vextension_unit"; }
unsigned Vextension_unit::threads() const { return 1; }
void Vextension_unit::prepareClone() const { contextp()->prepareClone(); }
void Vextension_unit::atClone() const {
    contextp()->threadPoolpOnClone();
}
