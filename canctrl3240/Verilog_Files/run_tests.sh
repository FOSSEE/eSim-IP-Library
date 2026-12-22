#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
work="$(mktemp -d)"
trap 'rm -f "$work"/*.vvp "$work"/*.log && rmdir "$work"' EXIT
iverilog -g2012 -Wall -s tb_can2_controller -o "$work"/tb_can2_controller.vvp rtl/can2_controller.v tb/tb_can2_controller.v
vvp "$work"/tb_can2_controller.vvp | tee "$work"/test.log
yosys -Q -p 'read_verilog -sv rtl/can2_controller.v; hierarchy -check -top can2_controller; proc; check -assert' | tail -n 7
verilator --lint-only -Wall --top-module can2_controller rtl/can2_controller.v
yosys -Q -p 'read_verilog -sv canctrl3240.v; hierarchy -check -top canctrl3240; proc; check -assert' | tail -n 7
verilator --lint-only -Wall --top-module canctrl3240 canctrl3240.v
