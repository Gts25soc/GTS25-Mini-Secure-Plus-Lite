#!/usr/bin/env bash
set -euo pipefail
ROOT="$(git rev-parse --show-toplevel)"
OUT="${1:-$ROOT/evidence/B06_REFERENCE_STA_LOCAL}"
OPENSTA_IMAGE="${OPENSTA_IMAGE:-gts25/opensta:3c32e3a2}"
mkdir -p "$OUT"

{
  echo "UTC=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "HEAD=$(git -C "$ROOT" rev-parse HEAD)"
  echo "BRANCH=$(git -C "$ROOT" branch --show-current)"
  echo "OPENSTA_IMAGE=$OPENSTA_IMAGE"
  echo "OPENSTA_VERSION=$(docker run --rm "$OPENSTA_IMAGE" -version 2>&1 | head -1)"
  echo "OPENSTA_IMAGE_ID=$(docker image inspect "$OPENSTA_IMAGE" --format '{{.Id}}')"
} | tee "$OUT/tool_versions.txt"

bash "$ROOT/scripts/run_b05_generic_synthesis.sh" "$OUT/b05_replay" 2>&1 | tee "$OUT/b05_replay.log"
grep -q 'B05_GENERIC_SYNTHESIS_AND_AREA_FIT=PASS' "$OUT/b05_replay/result.txt"
docker run --rm \
  -e B06_OUT=/out \
  -e B06_ROOT=/work \
  -v "$ROOT:/work:ro" \
  -v "$OUT:/out" \
  "$OPENSTA_IMAGE" /work/scripts/b06_reference_sta.tcl \
  2>&1 | tee "$OUT/opensta.log"

grep -q 'B06_CHECK_SETUP=PASS' "$OUT/opensta.log"
grep -q 'B06_REFERENCE_STA=PASS' "$OUT/opensta.log"

sha256sum \
  "$ROOT/constraints/gts25_p1_min_core_reference.sdc" \
  "$ROOT/scripts/b06_reference_sta.tcl" \
  "$OUT/b05_replay/ihp_sg13g2_typ_netlist.v" \
  "$OUT/b05_replay/pdk/sg13g2_stdcell_typ_1p20V_25C.lib" \
  > "$OUT/source_sha256.txt"

SETUP_SLACK="$(awk '/worst slack/ {print $4}' "$OUT/worst_setup_slack.rpt" | tail -1)"
HOLD_SLACK="$(awk '/worst slack/ {print $4}' "$OUT/worst_hold_slack.rpt" | tail -1)"
case "$SETUP_SLACK" in
  ''|*[!0-9eE+.-]*) echo "B06_ERROR=unparsed_setup_slack:$SETUP_SLACK"; exit 4 ;;
esac
case "$HOLD_SLACK" in
  ''|*[!0-9eE+.-]*) echo "B06_ERROR=unparsed_hold_slack:$HOLD_SLACK"; exit 4 ;;
esac

REF_PERIOD_NS=100.0
MIN_PERIOD_NS="$(awk -v p="$REF_PERIOD_NS" -v s="$SETUP_SLACK" 'BEGIN { printf "%.6f", p-s }')"
REF_FMAX_MHZ="$(awk -v p="$MIN_PERIOD_NS" 'BEGIN { if (p <= 0) exit 2; printf "%.6f", 1000.0/p }')"

cat > "$OUT/timing_metrics.json" <<EOF
{
  "claim_class": "reference_open_pdk_core_sta_only",
  "reference_period_ns": $REF_PERIOD_NS,
  "worst_setup_slack_ns": $SETUP_SLACK,
  "worst_hold_slack_ns": $HOLD_SLACK,
  "derived_internal_min_period_ns": $MIN_PERIOD_NS,
  "derived_internal_fmax_mhz": $REF_FMAX_MHZ
}
EOF
{
  echo "B05_ENTRY_GATE=PASS"
  echo "B06_CHECK_SETUP=PASS"
  echo "B06_OPENSTA_REFERENCE_STA=PASS"
  echo "B06_REFERENCE_PERIOD_NS=$REF_PERIOD_NS"
  echo "B06_WORST_SETUP_SLACK_NS=$SETUP_SLACK"
  echo "B06_WORST_HOLD_SLACK_NS=$HOLD_SLACK"
  echo "B06_DERIVED_INTERNAL_MIN_PERIOD_NS=$MIN_PERIOD_NS"
  echo "B06_DERIVED_INTERNAL_FMAX_MHZ=$REF_FMAX_MHZ"
  echo "B06_REFERENCE_STA=PASS"
} | tee "$OUT/result.txt"
