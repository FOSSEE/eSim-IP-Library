#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
work="$(mktemp -d)"
trap 'rm -f "$work"/*.vvp "$work"/*.log && rmdir "$work"' EXIT
iverilog -g2012 -Wall -s tb_i2s_receiver -o "$work"/tb_i2s_receiver.vvp rtl/i2s_receiver.v tb/tb_i2s_receiver.v
vvp "$work"/tb_i2s_receiver.vvp | tee "$work"/test.log
iverilog -g2012 -Wall -DTEST_RTL -s tb_i2s_slots -o "$work/tb_i2s_slots.vvp" rtl/i2s_receiver.v tb/tb_i2s_slots.sv
vvp "$work/tb_i2s_slots.vvp" | tee -a "$work/test.log"
iverilog -g2012 -Wall -s tb_i2s_slots -o "$work/tb_i2s_slots.vvp" i2srx434.v tb/tb_i2s_slots.sv
vvp "$work/tb_i2s_slots.vvp" | tee -a "$work/test.log"
yosys -Q -p 'read_verilog -sv rtl/i2s_receiver.v; hierarchy -check -top i2s_receiver; proc; check -assert' | tail -n 7
verilator --lint-only -Wall --top-module i2s_receiver rtl/i2s_receiver.v
yosys -Q -p 'read_verilog -sv i2srx434.v; hierarchy -check -top i2srx434; proc; check -assert' | tail -n 7
verilator --lint-only -Wall --top-module i2srx434 i2srx434.v
