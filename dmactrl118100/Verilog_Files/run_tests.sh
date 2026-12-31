#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
work="$(mktemp -d)"
trap 'rm -f "$work"/*.vvp "$work"/*.log && rmdir "$work"' EXIT
iverilog -g2012 -Wall -s tb_dma_controller -o "$work"/tb_dma_controller.vvp rtl/dma_controller.v tb/tb_dma_controller.v
vvp "$work"/tb_dma_controller.vvp | tee "$work"/test.log
iverilog -g2012 -Wall -DTEST_RTL -s tb_dma_latency -o "$work/tb_dma_latency.vvp" rtl/dma_controller.v tb/tb_dma_latency.sv
vvp "$work/tb_dma_latency.vvp" | tee -a "$work/test.log"
iverilog -g2012 -Wall -s tb_dma_latency -o "$work/tb_dma_latency.vvp" dmactrl118100.v tb/tb_dma_latency.sv
vvp "$work/tb_dma_latency.vvp" | tee -a "$work/test.log"
yosys -Q -p 'read_verilog -sv rtl/dma_controller.v; hierarchy -check -top dma_controller; proc; check -assert' | tail -n 7
verilator --lint-only -Wall --top-module dma_controller rtl/dma_controller.v
yosys -Q -p 'read_verilog -sv dmactrl118100.v; hierarchy -check -top dmactrl118100; proc; check -assert' | tail -n 7
verilator --lint-only -Wall --top-module dmactrl118100 dmactrl118100.v
