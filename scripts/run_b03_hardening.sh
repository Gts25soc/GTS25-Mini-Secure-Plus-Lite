#!/usr/bin/env bash
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"
OUT="${1:-$ROOT/evidence/B03_HARDENING_LOCAL}"
mkdir -p "$OUT"

RTL=(
  "$ROOT/rtl/gts25/gts25_axi_burst_check.sv"
  "$ROOT/rtl/gts25/gts25_axi_burst_guard.sv"
  "$ROOT/rtl/gts25/gts25_p1_min_core.sv"
  "$ROOT/rtl/gts25/gts25_p1_min_serial_frontend.sv"
  "$ROOT/rtl/gts25/gts25_p1_min_serial_top.sv"
)

{
  echo "UTC=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "HEAD=$(git -C "$ROOT" rev-parse HEAD)"
  echo "BRANCH=$(git -C "$ROOT" branch --show-current)"
  echo "VERILATOR=$(verilator --version)"
  echo "YOSYS=$(yosys -V)"
} | tee "$OUT/tool_versions.txt"

# First preserve all prior functional guarantees and the B02 dependency audit.
bash "$ROOT/sim/scripts/run_verilator_p1_min_selfcheck.sh" 2>&1 | tee "$OUT/core_regression.log"
bash "$ROOT/sim/scripts/run_verilator_p1_min_serial_selfcheck.sh" 2>&1 | tee "$OUT/serial_hardening_regression.log"
bash "$ROOT/scripts/run_b02_rtl_audit.sh" "$OUT/b02_replay" 2>&1 | tee "$OUT/b02_replay.log"

# Strict warning inventory. Warnings do not terminate this exploratory run;
# B03 is promoted to PASS only when this count is zero or an explicit waiver
# is committed and referenced by the batch evidence.
verilator --lint-only -Wall -Wno-fatal \
  --top-module gts25_p1_min_serial_top \
  "${RTL[@]}" 2>&1 | tee "$OUT/verilator_lint.log"

LINT_WARNINGS=$(grep -c '^%Warning-' "$OUT/verilator_lint.log" || true)
LINT_ERRORS=$(grep -c '^%Error' "$OUT/verilator_lint.log" || true)
printf 'LINT_WARNINGS=%s\nLINT_ERRORS=%s\n' "$LINT_WARNINGS" "$LINT_ERRORS" | tee "$OUT/lint_summary.txt"

if [ "$LINT_ERRORS" -ne 0 ]; then
  echo 'B03_HARDENING=FAIL_LINT_ERROR' | tee "$OUT/result.txt"
  exit 3
fi

# Generic structural synthesis is retained as a route-independent hygiene gate.
yosys -Q -p "read_verilog -sv ${RTL[*]}; hierarchy -check -top gts25_p1_min_serial_top; synth -top gts25_p1_min_serial_top; check -assert; stat" \
  2>&1 | tee "$OUT/yosys_generic_synth.log"

# Required test markers.
grep -q 'P1_MIN_REGRESSION=PASS' "$OUT/core_regression.log"
grep -q 'P1_MIN_SERIAL_REGRESSION=PASS' "$OUT/serial_hardening_regression.log"
grep -q 'P1_MIN_SERIAL_HARDENING=PASS' "$OUT/serial_hardening_regression.log"
grep -q 'B02_RTL_AUDIT=PASS' "$OUT/b02_replay.log"
! grep -Eq 'ERROR:|Found and reported [1-9][0-9]* problems' "$OUT/yosys_generic_synth.log"

sha256sum "${RTL[@]}" > "$OUT/tapeout_source_sha256.txt"

if [ "$LINT_WARNINGS" -eq 0 ]; then
  echo 'B03_HARDENING=PASS' | tee "$OUT/result.txt"
else
  echo 'B03_HARDENING=LINT_REVIEW_REQUIRED' | tee "$OUT/result.txt"
fi
