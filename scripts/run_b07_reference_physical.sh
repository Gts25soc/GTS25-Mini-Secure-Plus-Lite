#!/usr/bin/env bash
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"
OUT="${1:-$ROOT/evidence/B07_REFERENCE_PHYSICAL_LOCAL}"
LIBRELANE_BIN="${B07_LIBRELANE_BIN:-librelane}"
PDK_ROOT="${B07_PDK_ROOT:-}"
PDK="ihp-sg13g2"
PDK_REV="5e6d592e4002946a4616f798c357f0f3c06cf3b6"
B06_BASE="fe41d1c46403f513390d45e784e8ef53e9f2eb1b"
RUN_TAG="b07_gate_$(git rev-parse --short=8 HEAD)"
RUN_DIR="$ROOT/physical/b07/runs/$RUN_TAG"
CFG="$ROOT/physical/b07/config.yaml"

mkdir -p "$OUT"
LIBRELANE_CMD="$(command -v "$LIBRELANE_BIN" 2>/dev/null || true)"
test -x "$LIBRELANE_CMD" || { echo "B07_ERROR=librelane_missing"; exit 2; }
test -n "$PDK_ROOT" || { echo "B07_ERROR=B07_PDK_ROOT_required"; exit 2; }
test -s "$CFG" || { echo "B07_ERROR=config_missing"; exit 2; }
git merge-base --is-ancestor "$B06_BASE" HEAD || { echo "B07_ERROR=B06_base_missing"; exit 3; }
PDK_LINK="$(readlink "$PDK_ROOT/$PDK" 2>/dev/null || true)"
case "$PDK_LINK" in
  *"$PDK_REV"*) ;;
  *) echo "B07_ERROR=pdk_revision_mismatch:$PDK_LINK"; exit 4 ;;
esac

{
  echo "UTC=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "HEAD=$(git rev-parse HEAD)"
  echo "BRANCH=$(git branch --show-current)"
  echo "LIBRELANE=$($LIBRELANE_CMD --version 2>&1 | head -1)"
  echo "PDK=$PDK"
  echo "PDK_REV=$PDK_REV"
  echo "B06_BASE=$B06_BASE"
  echo "RUN_TAG=$RUN_TAG"
} | tee "$OUT/tool_versions.txt"

sha256sum \
  physical/b07/config.yaml \
  physical/b07/gts25_p1_min_ref_chip_top.sv \
  physical/b07/gts25_p1_min_ref_chip.sdc \
  > "$OUT/source_sha256.txt"
rm -rf "$RUN_DIR"
set +e
"$LIBRELANE_CMD" \
  --docker-no-tty --dockerized --manual-pdk \
  --pdk-root "$PDK_ROOT" --pdk "$PDK" \
  --flow Chip --run-tag "$RUN_TAG" --overwrite \
  --to OpenROAD.STAMidPNR-2 -j "${B07_JOBS:-8}" \
  "$CFG" > "$OUT/librelane.log" 2>&1
FLOW_RC=$?
set -e
echo "B07_LIBRELANE_RC=$FLOW_RC" | tee "$OUT/flow_rc.txt"
test "$FLOW_RC" -eq 0 || { tail -120 "$OUT/librelane.log"; exit "$FLOW_RC"; }

FINAL="$RUN_DIR/final"
STA="$RUN_DIR/37-openroad-stamidpnr-2"
PDN="$RUN_DIR/22-openroad-generatepdn"
DPL="$RUN_DIR/33-openroad-detailedplacement"
test -s "$FINAL/metrics.json"
test -s "$FINAL/def/gts25_p1_min_ref_chip_top.def"
test -s "$FINAL/odb/gts25_p1_min_ref_chip_top.odb"
cp "$FINAL/metrics.json" "$OUT/final_metrics.json"
cp "$STA/checks.rpt" "$OUT/postcts_checks.rpt"
cp "$STA/ws.max.rpt" "$OUT/postcts_setup_slack.rpt"
cp "$STA/ws.min.rpt" "$OUT/postcts_hold_slack.rpt"
cp "$PDN/VDD-grid-errors.rpt" "$OUT/VDD-grid-errors.rpt"
cp "$PDN/VSS-grid-errors.rpt" "$OUT/VSS-grid-errors.rpt"
cp "$RUN_DIR/34-openroad-cts/cts.rpt" "$OUT/cts.rpt"

awk '/found 4 floating nets/{n=4; next} n>0{gsub(/^[[:space:]]+|[[:space:]]+$/,""); print; n--}' \
  "$RUN_DIR/31-openroad-repairdesignpostgpl/openroad-repairdesignpostgpl.log" \
  | sort -u > "$OUT/floating_power_nets.txt"

python3 - "$FINAL/metrics.json" "$OUT/metrics_summary.json" <<'PY'
import json, sys
src, dst = sys.argv[1:]
m = json.load(open(src, encoding="utf-8"))
c = "nom_typ_1p20V_25C"
keys = {
  "die_area_um2": "design__die__area",
  "core_area_um2": "design__core__area",
  "stdcell_utilization": "design__instance__utilization__stdcell",
  "power_grid_violations": "design__power_grid_violation__count",
  "placement_violations": "design__violations",
  "typ_max_slew_violations": f"design__max_slew_violation__count__corner:{c}",
}
keys.update({
  "typ_max_cap_violations": f"design__max_cap_violation__count__corner:{c}",
  "typ_max_fanout_violations": f"design__max_fanout_violation__count__corner:{c}",
  "typ_setup_wns_ns": f"timing__setup__wns__corner:{c}",
  "typ_hold_wns_ns": f"timing__hold__wns__corner:{c}",
  "typ_setup_tns_ns": f"timing__setup__tns__corner:{c}",
  "typ_hold_tns_ns": f"timing__hold__tns__corner:{c}",
  "typ_setup_worst_slack_ns": f"timing__setup__ws__corner:{c}",
  "typ_hold_worst_slack_ns": f"timing__hold__ws__corner:{c}",
  "clock_skew_setup_ns": f"clock__skew__worst_setup__corner:{c}",
  "clock_skew_hold_ns": f"clock__skew__worst_hold__corner:{c}",
})
r = {name: m.get(key) for name, key in keys.items()}
required_zero = [
  "power_grid_violations", "placement_violations", "typ_max_slew_violations",
  "typ_max_cap_violations", "typ_max_fanout_violations", "typ_setup_wns_ns",
  "typ_hold_wns_ns", "typ_setup_tns_ns", "typ_hold_tns_ns",
]
missing = [k for k, v in r.items() if v is None]
if missing: raise SystemExit("B07_ERROR=missing_metrics:" + ",".join(missing))
if any(float(r[k]) != 0 for k in required_zero):
    raise SystemExit("B07_ERROR=nonzero_gate_metric:" + json.dumps(r, sort_keys=True))
if float(r["typ_setup_worst_slack_ns"]) <= 0 or float(r["typ_hold_worst_slack_ns"]) <= 0:
    raise SystemExit("B07_ERROR=nonpositive_reference_slack")
if float(r["stdcell_utilization"]) > 0.65:
    raise SystemExit("B07_ERROR=reference_core_utilization_above_65pct")
r["claim_class"] = "reference_open_pdk_physical_through_postcts_typical_corner"
json.dump(r, open(dst, "w", encoding="utf-8"), indent=2, sort_keys=True)
print(json.dumps(r, indent=2, sort_keys=True))
PY
test -z "$(tr -d '[:space:]' < "$OUT/VDD-grid-errors.rpt")" || { echo "B07_ERROR=VDD_grid_errors"; exit 5; }
test -z "$(tr -d '[:space:]' < "$OUT/VSS-grid-errors.rpt")" || { echo "B07_ERROR=VSS_grid_errors"; exit 5; }
printf '%s\n' IOVDD IOVSS VDD VSS | sort > "$OUT/expected_floating_power_nets.txt"
diff -u "$OUT/expected_floating_power_nets.txt" "$OUT/floating_power_nets.txt" \
  > "$OUT/floating_power_nets.diff" || { cat "$OUT/floating_power_nets.diff"; exit 6; }

cp "$PDN/openroad-generatepdn.log" "$OUT/pdn.log"
PDN_WARN_COUNT="$(grep -c 'PDN-0110' "$OUT/pdn.log" || true)"
test "$PDN_WARN_COUNT" -le 1 || { echo "B07_ERROR=unexpected_PDN_warning_count:$PDN_WARN_COUNT"; exit 7; }

{
  echo "B06_ENTRY_COMMIT=PASS"
  echo "B07_LIBRELANE_CHIP_TO_POSTCTS=PASS"
  echo "B07_PAD_RING_AND_BONDPADS=PASS"
  echo "B07_POWER_GRID_CHECK=PASS"
  echo "B07_DETAILED_PLACEMENT=PASS"
  echo "B07_CTS_TYPICAL_TIMING=PASS"
  echo "B07_TYPICAL_FANOUT_SLEW_CAP=PASS"
  echo "B07_EXPECTED_FLOATING_POWER_RAILS=PASS"
  echo "B07_BOUNDED_PDN_WARNING_COUNT=$PDN_WARN_COUNT"
  echo "B07_REFERENCE_PHYSICAL_IMPLEMENTATION=PASS"
} | tee "$OUT/result.txt"

find "$OUT" -type f ! -name evidence_sha256.txt -print0 | sort -z | xargs -0 sha256sum > "$OUT/evidence_sha256.txt"
