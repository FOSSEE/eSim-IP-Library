#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
work="$(mktemp -d)"
trap 'rm -f "$work"/*.vvp "$work"/*.log && rmdir "$work"' EXIT
iverilog -g2012 -Wall -s tb_fft_core -o "$work"/tb_fft_core.vvp rtl/fft_core.v tb/tb_fft_core.v
vvp "$work"/tb_fft_core.vvp | tee "$work"/test.log
yosys -Q -p 'read_verilog -sv rtl/fft_core.v; hierarchy -check -top fft_core; proc; check -assert' | tail -n 7
verilator --lint-only -Wall --top-module fft_core rtl/fft_core.v
yosys -Q -p 'read_verilog -sv fft3635.v; hierarchy -check -top fft3635; proc; check -assert' | tail -n 7
verilator --lint-only -Wall --top-module fft3635 fft3635.v
