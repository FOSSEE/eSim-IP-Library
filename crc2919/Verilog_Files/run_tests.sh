#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
work="$(mktemp -d)"
trap 'rm -f "$work"/*.vvp "$work"/*.log && rmdir "$work"' EXIT
iverilog -g2012 -Wall -s tb_crc16_ccitt -o "$work"/tb_crc16_ccitt.vvp crc2919.v tb/tb_crc16_ccitt.v
vvp "$work"/tb_crc16_ccitt.vvp | tee "$work"/test.log
yosys -Q -p 'read_verilog -sv crc2919.v; hierarchy -check -top crc2919; proc; check -assert' | tail -n 7
verilator --lint-only -Wall --top-module crc2919 crc2919.v
