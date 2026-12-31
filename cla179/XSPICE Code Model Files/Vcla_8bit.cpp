// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Model implementation (design independent parts)

#include "Vcla_8bit__pch.h"

//============================================================
// Constructors

Vcla_8bit::Vcla_8bit(VerilatedContext* _vcontextp__, const char* _vcname__)
    : VerilatedModel{*_vcontextp__}
    , vlSymsp{new Vcla_8bit__Syms(contextp(), _vcname__, this)}
    , A{vlSymsp->TOP.A}
    , B{vlSymsp->TOP.B}
    , Cin{vlSymsp->TOP.Cin}
    , SUM{vlSymsp->TOP.SUM}
    , Cout{vlSymsp->TOP.Cout}
    , rootp{&(vlSymsp->TOP)}
{
    // Register model with the context
    contextp()->addModel(this);
}

Vcla_8bit::Vcla_8bit(const char* _vcname__)
    : Vcla_8bit(Verilated::threadContextp(), _vcname__)
{
}

//============================================================
// Destructor

Vcla_8bit::~Vcla_8bit() {
    delete vlSymsp;
}

//============================================================
// Evaluation function

#ifdef VL_DEBUG
void Vcla_8bit___024root___eval_debug_assertions(Vcla_8bit___024root* vlSelf);
#endif  // VL_DEBUG
void Vcla_8bit___024root___eval_static(Vcla_8bit___024root* vlSelf);
void Vcla_8bit___024root___eval_initial(Vcla_8bit___024root* vlSelf);
void Vcla_8bit___024root___eval_settle(Vcla_8bit___024root* vlSelf);
void Vcla_8bit___024root___eval(Vcla_8bit___024root* vlSelf);

void Vcla_8bit::eval_step() {
    VL_DEBUG_IF(VL_DBG_MSGF("+++++TOP Evaluate Vcla_8bit::eval_step\n"); );
#ifdef VL_DEBUG
    // Debug assertions
    Vcla_8bit___024root___eval_debug_assertions(&(vlSymsp->TOP));
#endif  // VL_DEBUG
    vlSymsp->__Vm_deleter.deleteAll();
    if (VL_UNLIKELY(!vlSymsp->__Vm_didInit)) {
        VL_DEBUG_IF(VL_DBG_MSGF("+ Initial\n"););
        Vcla_8bit___024root___eval_static(&(vlSymsp->TOP));
        Vcla_8bit___024root___eval_initial(&(vlSymsp->TOP));
        Vcla_8bit___024root___eval_settle(&(vlSymsp->TOP));
        vlSymsp->__Vm_didInit = true;
    }
    VL_DEBUG_IF(VL_DBG_MSGF("+ Eval\n"););
    Vcla_8bit___024root___eval(&(vlSymsp->TOP));
    // Evaluate cleanup
    Verilated::endOfEval(vlSymsp->__Vm_evalMsgQp);
}

//============================================================
// Events and timing
bool Vcla_8bit::eventsPending() { return false; }

uint64_t Vcla_8bit::nextTimeSlot() {
    VL_FATAL_MT(__FILE__, __LINE__, "", "No delays in the design");
    return 0;
}

//============================================================
// Utilities

const char* Vcla_8bit::name() const {
    return vlSymsp->name();
}

//============================================================
// Invoke final blocks

void Vcla_8bit___024root___eval_final(Vcla_8bit___024root* vlSelf);

VL_ATTR_COLD void Vcla_8bit::final() {
    contextp()->executingFinal(true);
    Vcla_8bit___024root___eval_final(&(vlSymsp->TOP));
    contextp()->executingFinal(false);
}

//============================================================
// Implementations of abstract methods from VerilatedModel

const char* Vcla_8bit::hierName() const { return vlSymsp->name(); }
const char* Vcla_8bit::modelName() const { return "Vcla_8bit"; }
unsigned Vcla_8bit::threads() const { return 1; }
void Vcla_8bit::prepareClone() const { contextp()->prepareClone(); }
void Vcla_8bit::atClone() const {
    contextp()->threadPoolpOnClone();
}
