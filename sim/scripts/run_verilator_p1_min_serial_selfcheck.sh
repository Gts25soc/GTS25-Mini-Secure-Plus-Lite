#!/usr/bin/env bash
set -euo pipefail
ROOT="$(git rev-parse --show-toplevel)"
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/gts25_p1_min_serial.XXXXXX")"
echo "VERILATOR_VERSION=$(verilator --version)"
echo "BUILD_DIR=$BUILD_DIR"
verilator --binary --timing --assert -Wno-fatal \
  --top-module tb_gts25_p1_min_serial_top \
  --Mdir "$BUILD_DIR/obj_dir" \
  "$ROOT/rtl/gts25/gts25_axi_burst_check.sv" \
  "$ROOT/rtl/gts25/gts25_axi_burst_guard.sv" \
  "$ROOT/rtl/gts25/gts25_p1_min_core.sv" \
  "$ROOT/rtl/gts25/gts25_p1_min_serial_frontend.sv" \
  "$ROOT/rtl/gts25/gts25_p1_min_serial_top.sv" \
  "$ROOT/sim/tb/tb_gts25_p1_min_serial_top.sv"
"$BUILD_DIR/obj_dir/Vtb_gts25_p1_min_serial_top"
