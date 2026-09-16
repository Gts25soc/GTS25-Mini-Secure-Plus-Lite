#!/usr/bin/env bash
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"
OUT="${1:-$ROOT/evidence/B02_RTL_AUDIT_LOCAL}"
mkdir -p "$OUT"

TAPEOUT_FILES=(
  rtl/gts25/gts25_axi_burst_check.sv
  rtl/gts25/gts25_axi_burst_guard.sv
  rtl/gts25/gts25_p1_min_core.sv
  rtl/gts25/gts25_p1_min_serial_frontend.sv
  rtl/gts25/gts25_p1_min_serial_top.sv
)
printf '%s\n' "${TAPEOUT_FILES[@]}" > "$OUT/tapeout_sources.txt"

for f in "${TAPEOUT_FILES[@]}"; do
  test -f "$ROOT/$f" || { echo "MISSING=$f"; exit 2; }
done

# Exact provenance for the two reused full-SoC blocks.
test "$(git -C "$ROOT" hash-object rtl/gts25/gts25_axi_burst_check.sv)" = "c8e505c0f4d12e2da0de6f1a561761a87da08942"
test "$(git -C "$ROOT" hash-object rtl/gts25/gts25_axi_burst_guard.sv)" = "5f5733e7367034ed323494c55ded3fd8fa682750"

# Fail on constructs/dependency markers forbidden in the first Lite tapeout top.
BANNED='(_stub|stub_|proxy|`include|import[[:space:]]+"DPI|DPI-C|blackbox|\$readmem|\$fopen|\$system)'
if grep -Eni "$BANNED" "${TAPEOUT_FILES[@]/#/$ROOT/}" > "$OUT/banned_patterns.txt"; then
  cat "$OUT/banned_patterns.txt"
  echo B02_BANNED_PATTERN_FOUND
  exit 3
else
  : > "$OUT/banned_patterns.txt"
fi

# Yosys hierarchy closure: no unresolved instantiated module is permitted.
yosys -Q -p "read_verilog -sv \
  $ROOT/rtl/gts25/gts25_axi_burst_check.sv \
  $ROOT/rtl/gts25/gts25_axi_burst_guard.sv \
  $ROOT/rtl/gts25/gts25_p1_min_core.sv \
  $ROOT/rtl/gts25/gts25_p1_min_serial_frontend.sv \
  $ROOT/rtl/gts25/gts25_p1_min_serial_top.sv; \
  hierarchy -check -top gts25_p1_min_serial_top; \
  check -assert; stat" 2>&1 | tee "$OUT/yosys_hierarchy_audit.log"

sha256sum "${TAPEOUT_FILES[@]/#/$ROOT/}" > "$OUT/source_sha256.txt"
{
  echo "HEAD=$(git -C "$ROOT" rev-parse HEAD)"
  echo "YOSYS=$(yosys -V)"
  echo "TAPEOUT_TOP=gts25_p1_min_serial_top"
  echo "SOURCE_COUNT=${#TAPEOUT_FILES[@]}"
  echo "B02_RTL_AUDIT=PASS"
} | tee "$OUT/result.txt"
