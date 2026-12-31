// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Model implementation (design independent parts)

#include "Vhamming_distance__pch.h"

//============================================================
// Constructors

Vhamming_distance::Vhamming_distance(VerilatedContext* _vcontextp__, const char* _vcname__)
    : VerilatedModel{*_vcontextp__}
    , vlSymsp{new Vhamming_distance__Syms(contextp(), _vcname__, this)}
    , A{vlSymsp->TOP.A}
    , B{vlSymsp->TOP.B}
    , HD{vlSymsp->TOP.HD}
    , rootp{&(vlSymsp->TOP)}
{
    // Register model with the context
    contextp()->addModel(this);
}

Vhamming_distance::Vhamming_distance(const char* _vcname__)
    : Vhamming_distance(Verilated::threadContextp(), _vcname__)
{
}

//============================================================
// Destructor

Vhamming_distance::~Vhamming_distance() {
    delete vlSymsp;
}

//============================================================
// Evaluation function

#ifdef VL_DEBUG
void Vhamming_distance___024root___eval_debug_assertions(Vhamming_distance___024root* vlSelf);
#endif  // VL_DEBUG
void Vhamming_distance___024root___eval_static(Vhamming_distance___024root* vlSelf);
void Vhamming_distance___024root___eval_initial(Vhamming_distance___024root* vlSelf);
void Vhamming_distance___024root___eval_settle(Vhamming_distance___024root* vlSelf);
void Vhamming_distance___024root___eval(Vhamming_distance___024root* vlSelf);

void Vhamming_distance::eval_step() {
    VL_DEBUG_IF(VL_DBG_MSGF("+++++TOP Evaluate Vhamming_distance::eval_step\n"); );
#ifdef VL_DEBUG
    // Debug assertions
    Vhamming_distance___024root___eval_debug_assertions(&(vlSymsp->TOP));
#endif  // VL_DEBUG
    vlSymsp->__Vm_deleter.deleteAll();
    if (VL_UNLIKELY(!vlSymsp->__Vm_didInit)) {
        VL_DEBUG_IF(VL_DBG_MSGF("+ Initial\n"););
        Vhamming_distance___024root___eval_static(&(vlSymsp->TOP));
        Vhamming_distance___024root___eval_initial(&(vlSymsp->TOP));
        Vhamming_distance___024root___eval_settle(&(vlSymsp->TOP));
        vlSymsp->__Vm_didInit = true;
    }
    VL_DEBUG_IF(VL_DBG_MSGF("+ Eval\n"););
    Vhamming_distance___024root___eval(&(vlSymsp->TOP));
    // Evaluate cleanup
    Verilated::endOfEval(vlSymsp->__Vm_evalMsgQp);
}

//============================================================
// Events and timing
bool Vhamming_distance::eventsPending() { return false; }

uint64_t Vhamming_distance::nextTimeSlot() {
    VL_FATAL_MT(__FILE__, __LINE__, "", "No delays in the design");
    return 0;
}

//============================================================
// Utilities

const char* Vhamming_distance::name() const {
    return vlSymsp->name();
}

//============================================================
// Invoke final blocks

void Vhamming_distance___024root___eval_final(Vhamming_distance___024root* vlSelf);

VL_ATTR_COLD void Vhamming_distance::final() {
    contextp()->executingFinal(true);
    Vhamming_distance___024root___eval_final(&(vlSymsp->TOP));
    contextp()->executingFinal(false);
}

//============================================================
// Implementations of abstract methods from VerilatedModel

const char* Vhamming_distance::hierName() const { return vlSymsp->name(); }
const char* Vhamming_distance::modelName() const { return "Vhamming_distance"; }
unsigned Vhamming_distance::threads() const { return 1; }
void Vhamming_distance::prepareClone() const { contextp()->prepareClone(); }
void Vhamming_distance::atClone() const {
    contextp()->threadPoolpOnClone();
}
