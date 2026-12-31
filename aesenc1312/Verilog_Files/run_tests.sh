#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
work="$(mktemp -d)"
trap 'rm -f "$work"/*.vvp "$work"/*.log && rmdir "$work"' EXIT
iverilog -g2012 -Wall -s tb_aes128 -o "$work"/tb_aes128.vvp aesenc1312.v tb/tb_aes128.v
vvp "$work"/tb_aes128.vvp | tee "$work"/test.log
iverilog -g2012 -Wall -s tb_aes128_stream -o "$work"/tb_aes128_stream.vvp aesenc1312.v tb/tb_aes128_stream.v
vvp "$work"/tb_aes128_stream.vvp | tee -a "$work"/test.log
yosys -Q -p 'read_verilog -sv aesenc1312.v; hierarchy -check -top aesenc1312; proc; check -assert' | tail -n 7
verilator --lint-only -Wall --top-module aesenc1312 aesenc1312.v
