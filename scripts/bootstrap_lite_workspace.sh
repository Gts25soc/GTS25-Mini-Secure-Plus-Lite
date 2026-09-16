#!/usr/bin/env bash
set -euo pipefail

ROOT="/home/gts25/GTS25_ACTIVE"
NEW="$ROOT/GTS25-Mini-Secure-Plus-Lite"
OLD="$ROOT/worktrees/p1_min_stage2"
REPO="git@github.com:Gts25soc/GTS25-Mini-Secure-Plus-Lite.git"

if [ -e "$NEW/.git" ]; then
  git -C "$NEW" fetch origin
  git -C "$NEW" checkout main
  git -C "$NEW" pull --ff-only origin main
else
  git clone "$REPO" "$NEW"
fi

required=(
  rtl/gts25/gts25_p1_min_core.sv
  rtl/gts25/gts25_p1_min_serial_frontend.sv
  rtl/gts25/gts25_p1_min_serial_top.sv
  rtl/gts25/gts25_axi_burst_check.sv
  rtl/gts25/gts25_axi_burst_guard.sv
  sim/scripts/run_verilator_p1_min_selfcheck.sh
  sim/scripts/run_verilator_p1_min_serial_selfcheck.sh
)
for f in "${required[@]}"; do
  test -f "$NEW/$f" || { echo "MISSING=$f"; exit 2; }
done

echo "LITE_WORKSPACE_READY=$NEW"
echo "SOURCE_ARCHIVE_WORKTREE=$OLD"
echo "NOTE=Do not delete the old worktree until the new regressions are rerun and migration is independently verified."
