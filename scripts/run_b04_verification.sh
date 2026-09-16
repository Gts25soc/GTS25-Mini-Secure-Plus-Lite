#!/usr/bin/env bash
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"
OUT="${1:-$ROOT/evidence/B04_VERIFICATION_LOCAL}"
mkdir -p "$OUT"

{
  echo "UTC=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "HEAD=$(git -C "$ROOT" rev-parse HEAD)"
  echo "BRANCH=$(git -C "$ROOT" branch --show-current)"
  echo "VERILATOR=$(verilator --version)"
  echo "YOSYS=$(yosys -V)"
} | tee "$OUT/tool_versions.txt"

# Preserve B03 as the entry gate. This fails immediately if B03 lint,
# functional regression, dependency audit or generic synthesis regresses.
bash "$ROOT/scripts/run_b03_hardening.sh" "$OUT/b03_replay" 2>&1 | tee "$OUT/b03_replay.log"

grep -q 'B03_HARDENING=PASS' "$OUT/b03_replay.log"

run_verilator_tb() {
  local top="$1"
  local outlog="$2"
  shift 2
  local build
  build="$(mktemp -d "${TMPDIR:-/tmp}/gts25_b04_${top}.XXXXXX")"
  verilator --binary --timing --assert -Wno-fatal \
    --top-module "$top" \
    --Mdir "$build/obj_dir" \
    "$@" 2>&1 | tee "$OUT/${outlog}_build.log"
  "$build/obj_dir/V${top}" 2>&1 | tee "$OUT/${outlog}.log"
}

run_verilator_tb tb_gts25_axi_burst_check burst_check \
  "$ROOT/rtl/gts25/gts25_axi_burst_check.sv" \
  "$ROOT/sim/tb/tb_gts25_axi_burst_check.sv"

grep -q 'B04_BURST_CHECK_REGRESSION=PASS' "$OUT/burst_check.log"
grep -q 'B04_RANDOM_BOUNDARY=PASS' "$OUT/burst_check.log"
grep -q 'B04_RANDOM_BOUNDARY_CASES=512' "$OUT/burst_check.log"

run_verilator_tb tb_gts25_p1_min_core_lifecycle core_lifecycle \
  "$ROOT/rtl/gts25/gts25_axi_burst_check.sv" \
  "$ROOT/rtl/gts25/gts25_axi_burst_guard.sv" \
  "$ROOT/rtl/gts25/gts25_p1_min_core.sv" \
  "$ROOT/sim/tb/tb_gts25_p1_min_core_lifecycle.sv"

grep -q 'B04_CORE_LIFECYCLE=PASS' "$OUT/core_lifecycle.log"

# Formal combinational safety proof for the authorization checker. Yosys is
# asked to prove every assertion for arbitrary checker inputs.
yosys -Q -p "read_verilog -formal -sv \
  $ROOT/rtl/gts25/gts25_axi_burst_check.sv \
  $ROOT/formal/gts25_axi_burst_check_formal.sv; \
  prep -top gts25_axi_burst_check_formal -flatten; \
  sat -verify -prove-asserts" 2>&1 | tee "$OUT/burst_check_formal.log"

grep -q 'SAT proof finished - no model found: SUCCESS' "$OUT/burst_check_formal.log"

sha256sum \
  "$ROOT/rtl/gts25/gts25_axi_burst_check.sv" \
  "$ROOT/rtl/gts25/gts25_axi_burst_guard.sv" \
  "$ROOT/rtl/gts25/gts25_p1_min_core.sv" \
  "$ROOT/rtl/gts25/gts25_p1_min_serial_frontend.sv" \
  "$ROOT/rtl/gts25/gts25_p1_min_serial_top.sv" \
  "$ROOT/formal/gts25_axi_burst_check_formal.sv" \
  "$ROOT/sim/tb/tb_gts25_axi_burst_check.sv" \
  "$ROOT/sim/tb/tb_gts25_p1_min_core_lifecycle.sv" \
  > "$OUT/source_sha256.txt"

echo 'B04_VERIFICATION=PASS' | tee "$OUT/result.txt"
