// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Model implementation (design independent parts)

#include "Vcsa__pch.h"

//============================================================
// Constructors

Vcsa::Vcsa(VerilatedContext* _vcontextp__, const char* _vcname__)
    : VerilatedModel{*_vcontextp__}
    , vlSymsp{new Vcsa__Syms(contextp(), _vcname__, this)}
    , A{vlSymsp->TOP.A}
    , B{vlSymsp->TOP.B}
    , C{vlSymsp->TOP.C}
    , SUM{vlSymsp->TOP.SUM}
    , CARRY{vlSymsp->TOP.CARRY}
    , rootp{&(vlSymsp->TOP)}
{
    // Register model with the context
    contextp()->addModel(this);
}

Vcsa::Vcsa(const char* _vcname__)
    : Vcsa(Verilated::threadContextp(), _vcname__)
{
}

//============================================================
// Destructor

Vcsa::~Vcsa() {
    delete vlSymsp;
}

//============================================================
// Evaluation function

#ifdef VL_DEBUG
void Vcsa___024root___eval_debug_assertions(Vcsa___024root* vlSelf);
#endif  // VL_DEBUG
void Vcsa___024root___eval_static(Vcsa___024root* vlSelf);
void Vcsa___024root___eval_initial(Vcsa___024root* vlSelf);
void Vcsa___024root___eval_settle(Vcsa___024root* vlSelf);
void Vcsa___024root___eval(Vcsa___024root* vlSelf);

void Vcsa::eval_step() {
    VL_DEBUG_IF(VL_DBG_MSGF("+++++TOP Evaluate Vcsa::eval_step\n"); );
#ifdef VL_DEBUG
    // Debug assertions
    Vcsa___024root___eval_debug_assertions(&(vlSymsp->TOP));
#endif  // VL_DEBUG
    vlSymsp->__Vm_deleter.deleteAll();
    if (VL_UNLIKELY(!vlSymsp->__Vm_didInit)) {
        VL_DEBUG_IF(VL_DBG_MSGF("+ Initial\n"););
        Vcsa___024root___eval_static(&(vlSymsp->TOP));
        Vcsa___024root___eval_initial(&(vlSymsp->TOP));
        Vcsa___024root___eval_settle(&(vlSymsp->TOP));
        vlSymsp->__Vm_didInit = true;
    }
    VL_DEBUG_IF(VL_DBG_MSGF("+ Eval\n"););
    Vcsa___024root___eval(&(vlSymsp->TOP));
    // Evaluate cleanup
    Verilated::endOfEval(vlSymsp->__Vm_evalMsgQp);
}

//============================================================
// Events and timing
bool Vcsa::eventsPending() { return false; }

uint64_t Vcsa::nextTimeSlot() {
    VL_FATAL_MT(__FILE__, __LINE__, "", "No delays in the design");
    return 0;
}

//============================================================
// Utilities

const char* Vcsa::name() const {
    return vlSymsp->name();
}

//============================================================
// Invoke final blocks

void Vcsa___024root___eval_final(Vcsa___024root* vlSelf);

VL_ATTR_COLD void Vcsa::final() {
    contextp()->executingFinal(true);
    Vcsa___024root___eval_final(&(vlSymsp->TOP));
    contextp()->executingFinal(false);
}

//============================================================
// Implementations of abstract methods from VerilatedModel

const char* Vcsa::hierName() const { return vlSymsp->name(); }
const char* Vcsa::modelName() const { return "Vcsa"; }
unsigned Vcsa::threads() const { return 1; }
void Vcsa::prepareClone() const { contextp()->prepareClone(); }
void Vcsa::atClone() const {
    contextp()->threadPoolpOnClone();
}
