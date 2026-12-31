// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Model implementation (design independent parts)

#include "Vleading_zero_detector__pch.h"

//============================================================
// Constructors

Vleading_zero_detector::Vleading_zero_detector(VerilatedContext* _vcontextp__, const char* _vcname__)
    : VerilatedModel{*_vcontextp__}
    , vlSymsp{new Vleading_zero_detector__Syms(contextp(), _vcname__, this)}
    , A{vlSymsp->TOP.A}
    , count{vlSymsp->TOP.count}
    , valid{vlSymsp->TOP.valid}
    , rootp{&(vlSymsp->TOP)}
{
    // Register model with the context
    contextp()->addModel(this);
}

Vleading_zero_detector::Vleading_zero_detector(const char* _vcname__)
    : Vleading_zero_detector(Verilated::threadContextp(), _vcname__)
{
}

//============================================================
// Destructor

Vleading_zero_detector::~Vleading_zero_detector() {
    delete vlSymsp;
}

//============================================================
// Evaluation function

#ifdef VL_DEBUG
void Vleading_zero_detector___024root___eval_debug_assertions(Vleading_zero_detector___024root* vlSelf);
#endif  // VL_DEBUG
void Vleading_zero_detector___024root___eval_static(Vleading_zero_detector___024root* vlSelf);
void Vleading_zero_detector___024root___eval_initial(Vleading_zero_detector___024root* vlSelf);
void Vleading_zero_detector___024root___eval_settle(Vleading_zero_detector___024root* vlSelf);
void Vleading_zero_detector___024root___eval(Vleading_zero_detector___024root* vlSelf);

void Vleading_zero_detector::eval_step() {
    VL_DEBUG_IF(VL_DBG_MSGF("+++++TOP Evaluate Vleading_zero_detector::eval_step\n"); );
#ifdef VL_DEBUG
    // Debug assertions
    Vleading_zero_detector___024root___eval_debug_assertions(&(vlSymsp->TOP));
#endif  // VL_DEBUG
    vlSymsp->__Vm_deleter.deleteAll();
    if (VL_UNLIKELY(!vlSymsp->__Vm_didInit)) {
        VL_DEBUG_IF(VL_DBG_MSGF("+ Initial\n"););
        Vleading_zero_detector___024root___eval_static(&(vlSymsp->TOP));
        Vleading_zero_detector___024root___eval_initial(&(vlSymsp->TOP));
        Vleading_zero_detector___024root___eval_settle(&(vlSymsp->TOP));
        vlSymsp->__Vm_didInit = true;
    }
    VL_DEBUG_IF(VL_DBG_MSGF("+ Eval\n"););
    Vleading_zero_detector___024root___eval(&(vlSymsp->TOP));
    // Evaluate cleanup
    Verilated::endOfEval(vlSymsp->__Vm_evalMsgQp);
}

//============================================================
// Events and timing
bool Vleading_zero_detector::eventsPending() { return false; }

uint64_t Vleading_zero_detector::nextTimeSlot() {
    VL_FATAL_MT(__FILE__, __LINE__, "", "No delays in the design");
    return 0;
}

//============================================================
// Utilities

const char* Vleading_zero_detector::name() const {
    return vlSymsp->name();
}

//============================================================
// Invoke final blocks

void Vleading_zero_detector___024root___eval_final(Vleading_zero_detector___024root* vlSelf);

VL_ATTR_COLD void Vleading_zero_detector::final() {
    contextp()->executingFinal(true);
    Vleading_zero_detector___024root___eval_final(&(vlSymsp->TOP));
    contextp()->executingFinal(false);
}

//============================================================
// Implementations of abstract methods from VerilatedModel

const char* Vleading_zero_detector::hierName() const { return vlSymsp->name(); }
const char* Vleading_zero_detector::modelName() const { return "Vleading_zero_detector"; }
unsigned Vleading_zero_detector::threads() const { return 1; }
void Vleading_zero_detector::prepareClone() const { contextp()->prepareClone(); }
void Vleading_zero_detector::atClone() const {
    contextp()->threadPoolpOnClone();
}
