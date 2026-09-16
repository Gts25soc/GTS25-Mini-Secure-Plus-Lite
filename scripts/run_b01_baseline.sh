#!/usr/bin/env bash
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"
OUT="${1:-$ROOT/evidence/B01_BASELINE_LOCAL}"
mkdir -p "$OUT"

{
  echo "UTC=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "HEAD=$(git -C "$ROOT" rev-parse HEAD)"
  echo "BRANCH=$(git -C "$ROOT" branch --show-current)"
  echo "GIT=$(git --version)"
  echo "VERILATOR=$(verilator --version)"
  echo "YOSYS=$(yosys -V)"
} | tee "$OUT/tool_versions.txt"

bash "$ROOT/sim/scripts/run_verilator_p1_min_selfcheck.sh" 2>&1 | tee "$OUT/core_regression.log"
bash "$ROOT/sim/scripts/run_verilator_p1_min_serial_selfcheck.sh" 2>&1 | tee "$OUT/serial_regression.log"

yosys -Q -p "read_verilog -sv \
  $ROOT/rtl/gts25/gts25_axi_burst_check.sv \
  $ROOT/rtl/gts25/gts25_axi_burst_guard.sv \
  $ROOT/rtl/gts25/gts25_p1_min_core.sv \
  $ROOT/rtl/gts25/gts25_p1_min_serial_frontend.sv \
  $ROOT/rtl/gts25/gts25_p1_min_serial_top.sv; \
  hierarchy -check -top gts25_p1_min_serial_top; \
  synth -top gts25_p1_min_serial_top; \
  check -assert; stat" 2>&1 | tee "$OUT/yosys_generic_synth.log"

grep -q 'P1_MIN_REGRESSION=PASS' "$OUT/core_regression.log"
grep -q 'P1_MIN_SERIAL_REGRESSION=PASS' "$OUT/serial_regression.log"
! grep -Eq 'ERROR:|Found and reported [1-9][0-9]* problems' "$OUT/yosys_generic_synth.log"

sha256sum \
  "$ROOT/rtl/gts25/gts25_axi_burst_check.sv" \
  "$ROOT/rtl/gts25/gts25_axi_burst_guard.sv" \
  "$ROOT/rtl/gts25/gts25_p1_min_core.sv" \
  "$ROOT/rtl/gts25/gts25_p1_min_serial_frontend.sv" \
  "$ROOT/rtl/gts25/gts25_p1_min_serial_top.sv" \
  "$ROOT/sim/tb/tb_gts25_p1_min_top.sv" \
  "$ROOT/sim/tb/tb_gts25_p1_min_serial_top.sv" \
  > "$OUT/source_sha256.txt"

echo 'B01_BASELINE=PASS' | tee "$OUT/result.txt"
