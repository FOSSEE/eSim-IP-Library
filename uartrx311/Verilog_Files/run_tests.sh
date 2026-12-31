#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
work="$(mktemp -d)"
trap 'rm -f "$work"/*.vvp "$work"/*.log && rmdir "$work"' EXIT
iverilog -g2012 -Wall -s tb_uart_rx -o "$work"/tb_uart_rx.vvp uartrx311.v tb/tb_uart_rx.v
vvp "$work"/tb_uart_rx.vvp | tee "$work"/test.log
yosys -Q -p 'read_verilog -sv uartrx311.v; hierarchy -check -top uartrx311; proc; check -assert' | tail -n 7
verilator --lint-only -Wall --top-module uartrx311 uartrx311.v
