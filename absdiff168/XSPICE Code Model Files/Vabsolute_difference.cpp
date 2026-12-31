// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Model implementation (design independent parts)

#include "Vabsolute_difference__pch.h"

//============================================================
// Constructors

Vabsolute_difference::Vabsolute_difference(VerilatedContext* _vcontextp__, const char* _vcname__)
    : VerilatedModel{*_vcontextp__}
    , vlSymsp{new Vabsolute_difference__Syms(contextp(), _vcname__, this)}
    , A{vlSymsp->TOP.A}
    , B{vlSymsp->TOP.B}
    , DIFF{vlSymsp->TOP.DIFF}
    , rootp{&(vlSymsp->TOP)}
{
    // Register model with the context
    contextp()->addModel(this);
}

Vabsolute_difference::Vabsolute_difference(const char* _vcname__)
    : Vabsolute_difference(Verilated::threadContextp(), _vcname__)
{
}

//============================================================
// Destructor

Vabsolute_difference::~Vabsolute_difference() {
    delete vlSymsp;
}

//============================================================
// Evaluation function

#ifdef VL_DEBUG
void Vabsolute_difference___024root___eval_debug_assertions(Vabsolute_difference___024root* vlSelf);
#endif  // VL_DEBUG
void Vabsolute_difference___024root___eval_static(Vabsolute_difference___024root* vlSelf);
void Vabsolute_difference___024root___eval_initial(Vabsolute_difference___024root* vlSelf);
void Vabsolute_difference___024root___eval_settle(Vabsolute_difference___024root* vlSelf);
void Vabsolute_difference___024root___eval(Vabsolute_difference___024root* vlSelf);

void Vabsolute_difference::eval_step() {
    VL_DEBUG_IF(VL_DBG_MSGF("+++++TOP Evaluate Vabsolute_difference::eval_step\n"); );
#ifdef VL_DEBUG
    // Debug assertions
    Vabsolute_difference___024root___eval_debug_assertions(&(vlSymsp->TOP));
#endif  // VL_DEBUG
    vlSymsp->__Vm_deleter.deleteAll();
    if (VL_UNLIKELY(!vlSymsp->__Vm_didInit)) {
        VL_DEBUG_IF(VL_DBG_MSGF("+ Initial\n"););
        Vabsolute_difference___024root___eval_static(&(vlSymsp->TOP));
        Vabsolute_difference___024root___eval_initial(&(vlSymsp->TOP));
        Vabsolute_difference___024root___eval_settle(&(vlSymsp->TOP));
        vlSymsp->__Vm_didInit = true;
    }
    VL_DEBUG_IF(VL_DBG_MSGF("+ Eval\n"););
    Vabsolute_difference___024root___eval(&(vlSymsp->TOP));
    // Evaluate cleanup
    Verilated::endOfEval(vlSymsp->__Vm_evalMsgQp);
}

//============================================================
// Events and timing
bool Vabsolute_difference::eventsPending() { return false; }

uint64_t Vabsolute_difference::nextTimeSlot() {
    VL_FATAL_MT(__FILE__, __LINE__, "", "No delays in the design");
    return 0;
}

//============================================================
// Utilities

const char* Vabsolute_difference::name() const {
    return vlSymsp->name();
}

//============================================================
// Invoke final blocks

void Vabsolute_difference___024root___eval_final(Vabsolute_difference___024root* vlSelf);

VL_ATTR_COLD void Vabsolute_difference::final() {
    contextp()->executingFinal(true);
    Vabsolute_difference___024root___eval_final(&(vlSymsp->TOP));
    contextp()->executingFinal(false);
}

//============================================================
// Implementations of abstract methods from VerilatedModel

const char* Vabsolute_difference::hierName() const { return vlSymsp->name(); }
const char* Vabsolute_difference::modelName() const { return "Vabsolute_difference"; }
unsigned Vabsolute_difference::threads() const { return 1; }
void Vabsolute_difference::prepareClone() const { contextp()->prepareClone(); }
void Vabsolute_difference::atClone() const {
    contextp()->threadPoolpOnClone();
}
