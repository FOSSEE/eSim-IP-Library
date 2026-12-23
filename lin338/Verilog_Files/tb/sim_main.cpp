#include <iostream>
#include <verilated.h>
#include <verilated_vcd_c.h>
#include "Vlin_top.h"

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Verilated::traceEverOn(true);
    
    Vlin_top* top = new Vlin_top;
    VerilatedVcdC* tfp = new VerilatedVcdC;
    top->trace(tfp, 99);
    tfp->open("trace.vcd");
    
    // Initialize
    top->clk = 0;
    top->reset = 1;
    top->start = 0;
    
    int time = 0;
    
    // Reset pulse
    for (int i=0; i<10; i++) {
        top->clk = !top->clk;
        top->eval();
        tfp->dump(time++);
    }
    top->reset = 0;
    
    // Start pulse
    for (int i=0; i<20; i++) {
        top->clk = !top->clk;
        if (i > 5 && i < 15) top->start = 1; else top->start = 0;
        top->eval();
        tfp->dump(time++);
    }
    top->start = 0;
    
    int max_cycles = 10000;
    for (int i=0; i<max_cycles; i++) {
        top->clk = !top->clk;
        top->eval();
        tfp->dump(time++);
        
        if (top->clk == 1) { // posedge
            if (top->response_valid) {
                std::cout << "SUCCESS! response_valid went HIGH at cycle " << i/2 << std::endl;
                break;
            }
            if (top->checksum_error) {
                std::cout << "ERROR! checksum_error went HIGH at cycle " << i/2 << std::endl;
                break;
            }
        }
    }
    
    std::cout << "Done simulation. time=" << time << std::endl;
    
    tfp->close();
    delete top;
    return 0;
}
