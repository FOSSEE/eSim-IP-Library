#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
work="$(mktemp -d)"
trap 'rm -f "$work"/*.vvp "$work"/*.log && rmdir "$work"' EXIT
iverilog -g2012 -Wall -s tb_apb_register_bank -o "$work"/tb_apb_register_bank.vvp apbreg49162.v tb/tb_apb_register_bank.v
vvp "$work"/tb_apb_register_bank.vvp | tee "$work"/test.log
yosys -Q -p 'read_verilog -sv apbreg49162.v; hierarchy -check -top apbreg49162; proc; check -assert' | tail -n 7
verilator --lint-only -Wall --top-module apbreg49162 apbreg49162.v
