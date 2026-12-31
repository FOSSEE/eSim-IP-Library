// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Model implementation (design independent parts)

#include "Vbit_reversal__pch.h"

//============================================================
// Constructors

Vbit_reversal::Vbit_reversal(VerilatedContext* _vcontextp__, const char* _vcname__)
    : VerilatedModel{*_vcontextp__}
    , vlSymsp{new Vbit_reversal__Syms(contextp(), _vcname__, this)}
    , A{vlSymsp->TOP.A}
    , Y{vlSymsp->TOP.Y}
    , rootp{&(vlSymsp->TOP)}
{
    // Register model with the context
    contextp()->addModel(this);
}

Vbit_reversal::Vbit_reversal(const char* _vcname__)
    : Vbit_reversal(Verilated::threadContextp(), _vcname__)
{
}

//============================================================
// Destructor

Vbit_reversal::~Vbit_reversal() {
    delete vlSymsp;
}

//============================================================
// Evaluation function

#ifdef VL_DEBUG
void Vbit_reversal___024root___eval_debug_assertions(Vbit_reversal___024root* vlSelf);
#endif  // VL_DEBUG
void Vbit_reversal___024root___eval_static(Vbit_reversal___024root* vlSelf);
void Vbit_reversal___024root___eval_initial(Vbit_reversal___024root* vlSelf);
void Vbit_reversal___024root___eval_settle(Vbit_reversal___024root* vlSelf);
void Vbit_reversal___024root___eval(Vbit_reversal___024root* vlSelf);

void Vbit_reversal::eval_step() {
    VL_DEBUG_IF(VL_DBG_MSGF("+++++TOP Evaluate Vbit_reversal::eval_step\n"); );
#ifdef VL_DEBUG
    // Debug assertions
    Vbit_reversal___024root___eval_debug_assertions(&(vlSymsp->TOP));
#endif  // VL_DEBUG
    vlSymsp->__Vm_deleter.deleteAll();
    if (VL_UNLIKELY(!vlSymsp->__Vm_didInit)) {
        VL_DEBUG_IF(VL_DBG_MSGF("+ Initial\n"););
        Vbit_reversal___024root___eval_static(&(vlSymsp->TOP));
        Vbit_reversal___024root___eval_initial(&(vlSymsp->TOP));
        Vbit_reversal___024root___eval_settle(&(vlSymsp->TOP));
        vlSymsp->__Vm_didInit = true;
    }
    VL_DEBUG_IF(VL_DBG_MSGF("+ Eval\n"););
    Vbit_reversal___024root___eval(&(vlSymsp->TOP));
    // Evaluate cleanup
    Verilated::endOfEval(vlSymsp->__Vm_evalMsgQp);
}

//============================================================
// Events and timing
bool Vbit_reversal::eventsPending() { return false; }

uint64_t Vbit_reversal::nextTimeSlot() {
    VL_FATAL_MT(__FILE__, __LINE__, "", "No delays in the design");
    return 0;
}

//============================================================
// Utilities

const char* Vbit_reversal::name() const {
    return vlSymsp->name();
}

//============================================================
// Invoke final blocks

void Vbit_reversal___024root___eval_final(Vbit_reversal___024root* vlSelf);

VL_ATTR_COLD void Vbit_reversal::final() {
    contextp()->executingFinal(true);
    Vbit_reversal___024root___eval_final(&(vlSymsp->TOP));
    contextp()->executingFinal(false);
}

//============================================================
// Implementations of abstract methods from VerilatedModel

const char* Vbit_reversal::hierName() const { return vlSymsp->name(); }
const char* Vbit_reversal::modelName() const { return "Vbit_reversal"; }
unsigned Vbit_reversal::threads() const { return 1; }
void Vbit_reversal::prepareClone() const { contextp()->prepareClone(); }
void Vbit_reversal::atClone() const {
    contextp()->threadPoolpOnClone();
}
